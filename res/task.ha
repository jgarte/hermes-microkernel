use arch;
use caps;
use caps::{ctype};
use errno::{errno, EINVALID};
use mmu;
use sched;

// TODO: Figure out how to synchronize task state changes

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
	flags: task_flag,
	cspace: caps::cslot,
	vspace: caps::cslot,
};

static assert(size(task_state) <= mmu::PAGESIZE);

// Initializes a task capability.
export fn task_init(
	cslot: *caps::cslot,
	mem: *caps::capability,
) (*caps::capability | errno) = {
	let state = mmu::phys_tokernel(memory_alloc(mem, 1)?): *task_state;
	state.flags |= task_flag::SUSPENDED;
	arch_task_init(state);

	let cslot = cslot: *task;
	*cslot = task {
		header = ctype::TASK,
		state = state,
	};
	return cslot;
};

// Marks a task as suspended. If the the task is currently running, it is
// interrupted.
export fn task_suspend(cap: *caps::capability) (void | errno) = {
	let task = task_open(cap)?;
	task_update_flags(task, task.flags | task_flag::SUSPENDED);
};

// Resumes a suspended task.
export fn task_resume(cap: *caps::capability) (void | errno) = {
	let task = task_open(cap)?;
	task_update_flags(task, task.flags & ~task_flag::SUSPENDED);
};

fn task_update_flags(task: *task_state, new_flags: task_flag) void = {
	const before = task_can_schedule(task.flags);
	const after  = task_can_schedule(new_flags);
	if (before && !after) {
		sched::suspend(task);
	};
	if (!before && after) {
		sched::resume(task);
	};
	task.flags = new_flags;
};

fn task_can_schedule(flags: task_flag) bool = {
	def SCHEDULE_MASK = task_flag::SUSPENDED | task_flag::BLOCKED;
	return flags & SCHEDULE_MASK == 0;
};

fn task_open(cap: *caps::capability) (*task_state | errno) = {
	if (!caps::istype(cap, ctype::TASK)) {
		return EINVALID;
	};
	return (cap: *task).state;
};
