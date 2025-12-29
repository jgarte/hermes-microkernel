use arch::x86_64;
use atomic;
use hermes;
use test;
use uapi;
use uapi::{ctype, fault, map_flag};

type fault_test = struct {
	task: uapi::caddr,
	page: uapi::caddr,
	kind: fault,
};

@test fn task::pg_fault() void = {
	let word = 0u64;

	const task = test::task_init(&task_page_fault, &word)!;
	defer test::task_finish(&task);

	const ep = test::memory_alloc(ctype::ENDPOINT)!;
	defer hermes::destroy(ep)!;
	hermes::task_configure_fault(task.cap, ep)!;
	test::task_resume(&task)!;

	const page = test::memory_alloc(ctype::PAGE)!;
	defer hermes::destroy(page)!;

	let state = fault_test {
		task = task.cap,
		page = page,
		kind = ~0: fault,
	};
	hermes::recv(ep, fault_handlers, &state)!;
	assert(state.kind == fault::PF);

	for (atomic::loadu64(&word) == 0) {
		hermes::schedule();
	};

	let x: *int = 0x4320: uintptr: *int;
	assert(*x == 1337);
};

fn task_page_fault(task: uapi::caddr, user: nullable *opaque) void = {
	let word = user: *u64;
	let x: *int = 0x4320: uintptr: *int;
	*x = 1337;
	atomic::storeu64(word, 1);
};

fn handle_pg_fault(user: *opaque, errcode: u64, addr: uintptr) void = {
	let state = user: *fault_test;
	state.kind = fault::PF;
	assert(addr == 0x4320);
	arch_assert_pf(errcode);

	// Map page onto missing address and resume
	//
	// TODO: limitations in test::mmap can cause this to fuck up later
	// vspace stuff in the init process
	test::mmap(state.page, map_flag::RW, addr & ~(uapi::PAGESIZE - 1))!;

	// Any further faults should fail loudly
	hermes::task_configure_fault(state.task, ~0)!;
};

@test fn task::gp_fault() void = {
	const task = test::task_init(&task_gp_fault)!;
	defer test::task_finish(&task);

	const ep = test::memory_alloc(ctype::ENDPOINT)!;
	defer hermes::destroy(ep)!;
	hermes::task_configure_fault(task.cap, ep)!;
	test::task_resume(&task)!;

	let kind = ~0: fault;
	hermes::recv(ep, fault_handlers, &kind)!;
	assert(kind == fault::GP);
};

fn task_gp_fault(task: uapi::caddr, user: nullable *opaque) void = {
	x86_64::cli(); // Privileged instruction
};

fn handle_gp_fault(user: nullable *opaque) void = {
	let kind = user: *fault;
	*kind = fault::GP;
	hermes::skip_reply();
};

@test fn task::ud_fault() void = {
	const task = test::task_init(&task_ud_fault)!;
	defer test::task_finish(&task);

	const ep = test::memory_alloc(ctype::ENDPOINT)!;
	defer hermes::destroy(ep)!;
	hermes::task_configure_fault(task.cap, ep)!;
	test::task_resume(&task)!;

	let kind = ~0: fault;
	hermes::recv(ep, fault_handlers, &kind)!;
	assert(kind == fault::UD);
};

fn task_ud_fault(task: uapi::caddr, user: nullable *opaque) void = {
	x86_64::ud(); // Undefined instruction
};

fn handle_ud_fault(user: nullable *opaque) void = {
	let kind = user: *fault;
	*kind = fault::UD;
	hermes::skip_reply();
};

@test fn task::de_fault() void = {
	const task = test::task_init(&task_de_fault)!;
	defer test::task_finish(&task);

	const ep = test::memory_alloc(ctype::ENDPOINT)!;
	defer hermes::destroy(ep)!;
	hermes::task_configure_fault(task.cap, ep)!;
	test::task_resume(&task)!;

	let kind = ~0: fault;
	hermes::recv(ep, fault_handlers, &kind)!;
	assert(kind == fault::DE);
};

fn task_de_fault(task: uapi::caddr, user: nullable *opaque) void = {
	let x = 1u32, y = 0u32;
	assert(x / y == 0xDEADBEEF);
};

fn handle_de_fault(user: nullable *opaque) void = {
	let kind = user: *fault;
	*kind = fault::DE;
	hermes::skip_reply();
};

const fault_handlers: [_]*opaque = [
	&handle_gp_fault,
	&handle_pg_fault,
	&handle_ud_fault,
	&handle_de_fault,
	&handle_xm_fault,
];

fn handle_xm_fault(user: nullable *opaque) void = {
	let kind = user: *fault;
	*kind = fault::XM;
	hermes::skip_reply();
};
