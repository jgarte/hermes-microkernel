use errors::{errno};
use hermes;
use uapi;
use uapi::{ctype, map_flag};

export type task = struct {
	cap: uapi::caddr,
	vspace: *vspace,
	cspace: uapi::caddr,
	stack: [4]uapi::caddr,
};

// Initializes a new task. Use [[task_resume]] to start the task.
//
// If a cspace or vspace is not provided, use the init caps.
export fn task_init(
	entry: *fn(task: uapi::caddr, user: nullable *opaque) void,
	user: nullable *opaque = null,
	vs: nullable *vspace = null,
	cspace: uapi::caddr = ~0,
	cap: uapi::caddr = ~0,
) (task | errno) = {
	const vspace = match (vs) {
	case let vs: *vspace =>
		yield vs;
	case null =>
		yield &vspace_self;
	};
	if (cspace == ~0) {
		cspace = uapi::INIT_CADDR_CSPACE;
	};
	if (cap == ~0) {
		cap = memory_alloc(ctype::TASK)?;
	};

	let sp: uintptr = 0;
	let stack: [4]uapi::caddr = [@undefined...];
	for (let caddr &.. stack) {
		*caddr = memory_alloc(ctype::PAGE)?;
		sp = vspace_mmap(vspace, *caddr, map_flag::RW)?: uintptr;
	};
	sp += uapi::PAGESIZE;

	const ctx = arch_init_context(
		&task_entry: uintptr: u64,
		sp: u64,
		entry: uintptr: u64,
		user: uintptr: u64,
		cap: u64,
	);
	hermes::task_write_registers(cap, &ctx)?;
	hermes::task_configure(cap, cspace, vspace.cap)?;

	return task {
		cap = cap,
		vspace = vspace,
		cspace = cspace,
		stack = stack,
	};
};

// Frees state associated with a task.
export fn task_finish(task: *task) void = {
	// It's important to destroy the task before destroying its stack, in
	// case it's still running, so that we don't cause a page fault.
	hermes::destroy(task.cap)!;

	for (let page .. task.stack) {
		hermes::destroy(page)!;
	};
};

// Resumes a task.
export fn task_resume(task: *task) (void | errno) = {
	hermes::task_resume(task.cap)?;
};

// Suspends a task.
export fn task_suspend(task: *task) (void | errno) = {
	hermes::task_suspend(task.cap)?;
};

fn task_entry(
	ep: *fn(task: uapi::caddr, user: nullable *opaque) void,
	user: nullable *opaque,
	task: u64,
) void = {
	const task = task: uapi::caddr;
	ep(task, user);
	hermes::task_suspend(task)!;
	abort("task_entry: task running after suspend");
};
