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

export type task_state = struct {
	sched::task,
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
	sched::suspend(task.state);
};

// Resumes a suspended task.
export fn task_resume(cap: *caps::capability) (void | errno) = {
	const task = task_open(cap)?;
	sched::resume(task.state);
};

fn task_open(cap: *caps::capability) (*task | errno) = {
	if (!caps::istype(cap, ctype::TASK)) {
		return EINVALID;
	};
	return cap: *task;
};
