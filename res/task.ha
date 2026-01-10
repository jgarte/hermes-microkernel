use arch;
use caps;
use errors::{errno, EINVALID, EWRONGTYPE, ENOENT};
use log;
use mmu;
use sched;
use sync;
use types;
use uapi;
use uapi::{ctype};

export type task = struct {
	caps::capability,
	state: *task_state,
};

static assert(size(task) <= size(caps::cslot));

export type task_flag = enum uint {
	SUSPENDED	= 1 << 0,
	BLOCKED		= 1 << 1,
	FAULTED		= 1 << 2,
};

def MAX_FAULT_REG = 2;

export type task_state = struct {
	sched::task,
	lock: sync::spinlock,
	flags: task_flag,
	cspace: caps::cslot,
	reply: caps::cslot,
	fault: caps::cslot,
	fault_kind: uapi::fault,
	fault_info: [MAX_FAULT_REG]u64,
	blockq: nullable *blockq,
	blockq_link: types::list,
	reply_waiting: nullable *reply,
};

static assert(size(task_state) <= mmu::PAGESIZE);

// Initializes a task capability.
export fn task_init(
	cslot: *caps::cslot,
	mem: *caps::capability,
) (*caps::capability | errno) = {
	let state = mmu::phys_tokernel(memory_alloc(mem, 1)?): *task_state;
	state.flags |= task_flag::SUSPENDED;
	state.lock = sync::SPINLOCK_INIT;
	arch_task_init(state);

	let cslot = cslot: *task;
	*cslot = task {
		header = ctype::TASK,
		state = state,
	};
	return cslot;
};

// Configures the task's cspace and vspace capabilities.
//
// When assigning capabilities, EBUSY is returned if the applicable capability
// slots in the task state are already configured.
//
// When unassigning the cspace (i.e. cspace = null), EBUSY is returned if the
// task held the last reference to the cspace and the cspace is not empty.
export fn task_configure(
	cap: *caps::capability,
	cspace: nullable *caps::capability,
	vspace: nullable *caps::capability,
) (void | errno) = {
	let task = task_open(cap)?;

	const state = task_begin_state_change(task);
	defer task_end_state_change(task, state);

	if (task.flags & task_flag::SUSPENDED == 0) {
		return EINVALID;
	};

	match (cspace) {
	case let cspace: *caps::capability =>
		if (!caps::istype(cspace, ctype::CSPACE)) {
			return EWRONGTYPE;
		};
		caps::copy(&task.cspace, cspace)?;
	case null =>
		caps::destroy(&task.cspace)?;
	};

	match (vspace) {
	case let vspace: *caps::capability =>
		if (!caps::istype(vspace, ctype::VSPACE)) {
			return EWRONGTYPE;
		};
		caps::copy(&task.vspace, vspace)?;
	case null =>
		caps::destroy(&task.vspace)!;
	};
};

// Configures the fault handler for a task.
export fn task_configure_fault(
	cap: *caps::capability,
	fault: nullable *caps::capability,
) (void | errno) = {
	let task = task_open(cap)?;
	match (fault) {
	case let fault: *caps::capability =>
		if (!caps::istype(fault, ctype::ENDPOINT)) {
			return EWRONGTYPE;
		};
		caps::copy(&task.fault, fault)?;
	case null =>
		caps::destroy(&task.fault)!;
	};
};

// Marks a task as suspended. If the the task is currently running, it is
// interrupted.
export fn task_suspend(cap: *caps::capability) (void | errno) = {
	let task = task_open(cap)?;
	let task_cpu = task.cpu;

	const local_cpu = arch::getcpu();
	const current = arch::get_task(local_cpu): *task_state;

	const local = task_cpu == arch::getcpu();
	const suspend_self = task == current;
	if (suspend_self) {
		arch::set_abi_result(current, 0u64);
		arch::set_deferred_return();
	};

	const state = task_begin_state_change(task);
	task.flags |= task_flag::SUSPENDED;
	task_end_state_change(task, state);
	reply_finish(task);

	if (task_cpu == null) {
		return;
	};

	if (!local) {
		arch::ipi_schedule(task_cpu as *arch::cpu, true);
	};
};

// Resumes a suspended task.
export fn task_resume(cap: *caps::capability) (void | errno) = {
	let task = task_open(cap)?;

	const state = task_begin_state_change(task);
	defer task_end_state_change(task, state);

	task.flags &= ~task_flag::SUSPENDED;
};

// Sets the guard bits on the task's cspace.
export fn task_set_guard(
	cap: *caps::capability,
	guard: u32,
	bits: u8,
) (void | errno) = {
	let task = task_open(cap)?;

	sync::acquire(&task.lock);
	defer sync::release(&task.lock);

	cspace_set_guard(&task.cspace, guard, bits)?;
};

// Sets the affinity for a task.
export fn task_set_affinity(cap: *caps::capability, cpu: u32) (void | errno) = {
	let task = task_open(cap)?;

	sync::acquire(&task.lock);
	defer sync::release(&task.lock);

	const target = for (let cand &.. arch::cpus) {
		if (cand.id == cpu) {
			break cand;
		};
	} else {
		return ENOENT;
	};

	task.affinity = target;
	// TODO: Handle case where the reconfigured task is the caller

	match (task.cpu) {
	case let cpu: *arch::cpu =>
		if (task.cpu != target) {
			arch::ipi_schedule(cpu);
		};
	case null => void;
	};
};

// Unsets the affinity for a task.
export fn task_unset_affinity(cap: *caps::capability) (void | errno) = {
	let task = task_open(cap)?;
	sync::acquire(&task.lock);
	defer sync::release(&task.lock);
	task.affinity = null;
};

// Begin modifying the state of a task. See [[task_end_state_change]]. Acquires
// the task lock.
fn task_begin_state_change(task: *task_state) bool = {
	sync::acquire(&task.lock, 2);
	return task_can_schedule(task);
};

// Finish modifying the state of a task, updating the scheduler if necessary.
// Releases the task lock.
fn task_end_state_change(task: *task_state, before: bool) void = {
	const after = task_can_schedule(task);
	if (before && !after) {
		sched::suspend(task);
	};
	if (!before && after) {
		sched::resume(task);
	};
	sync::release(&task.lock);
};

// Returns true if the task can be scheduled.
export fn task_can_schedule(task: *task_state) bool = {
	def SCHEDULE_MASK = task_flag::SUSPENDED | task_flag::BLOCKED | task_flag::FAULTED;
	if (task.flags & SCHEDULE_MASK != 0) {
		return false;
	};
	if (!caps::istype(&task.vspace, ctype::VSPACE)) {
		return false;
	};
	if (!caps::istype(&task.cspace, ctype::CSPACE)) {
		return false;
	};
	return true;
};

// Handles a fault in userspace.
export fn handle_fault(fault: uapi::fault, r1: u64, r2: u64) never = {
	const task = arch::getcpu().task: *task_state;

	if (caps::istype(&task.fault, ctype::NULL)) {
		arch::log_context(&task.ctx);

		const state = task_begin_state_change(task);
		defer task_end_state_change(task, state);

		task.flags |= task_flag::SUSPENDED;
		sched::schedule();
	};

	cspace_lock_read(&task.cspace);
	defer cspace_unlock_read(&task.cspace);

	task.flags |= task_flag::FAULTED;
	task.fault_kind = fault;
	task.fault_info[0] = r1;
	task.fault_info[1] = r2;
	endpoint_fault(&task.fault)!;
	sched::schedule();
};

fn task_open(cap: *caps::capability) (*task_state | errno) = {
	if (!caps::istype(cap, ctype::TASK)) {
		return EINVALID;
	};
	return (cap: *task).state;
};

export const task_ctable = caps::ctable {
	copy = null, // TODO
	move = &caps::move_generic,
	destroy = &task_destroy,
};

fn task_destroy(cap: *caps::capability) (void | errno) = {
	const local_cpu = arch::getcpu();
	const caller = arch::get_task(local_cpu): *task_state;

	let task = task_open(cap)?;
	const task_cpu = task.cpu;
	const local = task_cpu == local_cpu;
	const destroy_self = caller == task;

	const phys = mmu::kernel_tophys(task);
	const mem = memory_from_phys(phys);
	const locked = memory_lock(mem);
	defer memory_unlock(locked);

	// Prevent race, see comment below.
	if (!caps::istype(cap, ctype::TASK)) {
		return;
	};

	const refcount = memory_get_refcount(locked, phys);
	const destroyed = memory_unref(locked, phys);

	if (!destroyed) {
		return;
	};

	// Process the task destruction
	let ok = false;
	defer if (!ok) {
		memory_ref(phys)!;
	};

	const state = task_begin_state_change(task);
	task.flags |= task_flag::SUSPENDED;
	task_end_state_change(task, state);

	// Unlock the caller's cspace to avoid deadlocks when sending the IPI to
	// a CPU that is busy with the same cspace.
	//
	// It's safe to do this even though we're in the middle of deleting a
	// capability because we hold the last reference to this capability and
	// the cslot cannot be reused until we update the header.
	//
	// We can technically have several tasks racing to delete the same task,
	// in the same cspace, in which case they'll get queued up behind the
	// memory lock and then return from the branch above.
	cspace_unlock_write(&caller.cspace);

	defer if (!destroy_self) {
		// Re-acquire the write lock so that SYS_call can dispose of it
		// XXX: Would be nice to have a way to skip this
		cspace_lock_write(&caller.cspace);
	};

	// If the task has an assigned CPU, shut it down
	match (task_cpu) {
	case let cpu: *arch::cpu =>
		// If the task is assigned to a remote CPU, make sure that it
		// stops running before we proceed.
		if (!local && arch::get_task(cpu) == &task.ctx) {
			arch::ipi_schedule(cpu, true);
		};
	case null =>
		void;
	};

	// If the task is blocking, take it off of the queue
	match (task.blockq) {
	case let queue: *blockq =>
		sync::acquire(&queue.lock);
		defer sync::release(&queue.lock);
		blockq_unlink(queue, task);
	case null =>
		void;
	};

	// Destroy any unresolved reply capabilities
	reply_finish(task);

	const cspace_mem = cspace_get_memory(&task.cspace);
	const vspace_mem = vspace_get_memory(&task.vspace);

	if (cspace_mem == mem) {
		cspace_destroy_unlocked(locked, &task.cspace)?;
	} else {
		caps::destroy(&task.cspace)?;
	};

	if (vspace_mem == mem) {
		vspace_destroy_unlocked(locked, &task.vspace)?;
	} else {
		caps::destroy(&task.vspace)?;
	};

	if (caps::istype(&task.fault, ctype::ENDPOINT)) {
		const fault_mem = endpoint_get_memory(&task.fault);
		if (fault_mem == mem) {
			endpoint_destroy_unlocked(locked, &task.fault)?;
		} else {
			caps::destroy(&task.fault)?;
		};
	};

	ok = true;
	cap.header = ctype::NULL;

	if (destroy_self) {
		arch::set_task(null);
		sched::schedule();
	};
};
