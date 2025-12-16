use arch;
use caps;
use errors::{errno, EINVALID, EWRONGTYPE, ENOENT};
use mmu;
use sched;
use sync;
use uapi::{ctype};

export type task = struct {
	caps::capability,
	state: *task_state,
};

static assert(size(task) <= size(caps::cslot));

export type task_flag = enum uint {
	SUSPENDED	= 1 << 0,
	BLOCKED		= 1 << 1,
};

export type task_state = struct {
	sched::task,
	lock: sync::spinlock,
	flags: task_flag,
	cspace: caps::cslot,
	affinity: (u32 | void),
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

// Marks a task as suspended. If the the task is currently running, it is
// interrupted.
export fn task_suspend(cap: *caps::capability) (void | errno) = {
	let task = task_open(cap)?;
	let task_cpu = task.cpu as *arch::cpu;

	const state = task_begin_state_change(task);
	task.flags |= task_flag::SUSPENDED;
	task_end_state_change(task, state);

	if (task_cpu == null) {
		return;
	};

	const self = arch::getcpu();
	if (task_cpu == self) {
		arch::set_abi_return(task, 0u64);
	} else {
		// TODO: send IPI to interrupt task
		abort();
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

	task.affinity = cpu;
	match (task.cpu) {
	case let cpu: *arch::cpu =>
		if (task.cpu != target) {
			abort(); // TODO: relocate task
		};
	case null => void;
	};
};

// Unsets the affinity for a task.
export fn task_unset_affinity(cap: *caps::capability) (void | errno) = {
	let task = task_open(cap)?;
	sync::acquire(&task.lock);
	defer sync::release(&task.lock);
	task.affinity = void;
};

// Begin modifying the state of a task. See [[task_end_state_change]]. Acquires
// the task lock.
fn task_begin_state_change(task: *task_state) bool = {
	sync::acquire(&task.lock);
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
	def SCHEDULE_MASK = task_flag::SUSPENDED | task_flag::BLOCKED;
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

fn task_open(cap: *caps::capability) (*task_state | errno) = {
	if (!caps::istype(cap, ctype::TASK)) {
		return EINVALID;
	};
	return (cap: *task).state;
};
