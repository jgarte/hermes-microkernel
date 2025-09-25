use arch;
use caps;
use caps::{ctype};
use errno::{errno, EINVALID};
use mmu;

// TODO: Figure out how to synchronize task state changes

export type task = struct {
	caps::capability,
	state: *task_state,
};

static assert(size(task) <= size(caps::cslot));

export type task_status = enum {
	SUSPENDED,
	BLOCKED,
	RUNNING,
};

export type task_state = struct {
	registers: arch::context,
	cspace: caps::cslot,
	vspace: caps::cslot,
	status: task_status,
	// Global task list
	link: task_list,
	// CPU-local task list
	cpu_link: task_list,
};

static assert(size(task_state) <= mmu::PAGESIZE);

export type task_list = struct {
	union {
		head: nullable *task_list,
		prev: nullable *task_list,
	},
	union {
		tail: nullable *task_list,
		next: nullable *task_list,
	},
};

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

fn task_open(cap: *caps::capability) (*task | errno) = {
	if (!caps::istype(cap, ctype::TASK)) {
		return EINVALID;
	};
	return cap: *task;
};
