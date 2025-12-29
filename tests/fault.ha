use arch::x86_64;
use hermes;
use test;
use uapi;
use uapi::{ctype, fault};

@test fn task::pg_fault() void = {
	const task = test::task_init(&task_page_fault)!;
	defer test::task_finish(&task);

	const ep = test::memory_alloc(ctype::ENDPOINT)!;
	hermes::task_configure_fault(task.cap, ep)!;
	test::task_resume(&task)!;

	let kind = ~0: fault;
	hermes::recv(ep, fault_handlers, &kind)!;
	assert(kind == fault::PF);
};

fn task_page_fault(task: uapi::caddr, user: nullable *opaque) void = {
	let x: *int = 42: uintptr: *int;
	*x = 1337;
};

@test fn task::gp_fault() void = {
	const task = test::task_init(&task_gp_fault)!;
	defer test::task_finish(&task);

	const ep = test::memory_alloc(ctype::ENDPOINT)!;
	hermes::task_configure_fault(task.cap, ep)!;
	test::task_resume(&task)!;

	let kind = ~0: fault;
	hermes::recv(ep, fault_handlers, &kind)!;
	assert(kind == fault::GP);
};

fn task_gp_fault(task: uapi::caddr, user: nullable *opaque) void = {
	x86_64::cli(); // Privileged instruction
};

@test fn task::de_fault() void = {
	const task = test::task_init(&task_de_fault)!;
	defer test::task_finish(&task);

	const ep = test::memory_alloc(ctype::ENDPOINT)!;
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

@test fn task::ud_fault() void = {
	const task = test::task_init(&task_ud_fault)!;
	defer test::task_finish(&task);

	const ep = test::memory_alloc(ctype::ENDPOINT)!;
	hermes::task_configure_fault(task.cap, ep)!;
	test::task_resume(&task)!;

	let kind = ~0: fault;
	hermes::recv(ep, fault_handlers, &kind)!;
	assert(kind == fault::UD);
};

fn task_ud_fault(task: uapi::caddr, user: nullable *opaque) void = {
	x86_64::ud(); // Undefined instruction
};

const fault_handlers: [_]*opaque = [
	&handle_gp_fault,
	&handle_pg_fault,
	&handle_ud_fault,
	&handle_de_fault,
	&handle_xm_fault,
];

fn handle_gp_fault(user: nullable *opaque) void = {
	let kind = user: *fault;
	*kind = fault::GP;
	hermes::skip_reply();
};

fn handle_pg_fault(user: *opaque, errcode: u64, addr: u64) void = {
	let kind = user: *fault;
	*kind = fault::PF;
	assert(addr == 42);
	arch_assert_pf(errcode);
	hermes::skip_reply();
};

fn handle_ud_fault(user: nullable *opaque) void = {
	let kind = user: *fault;
	*kind = fault::UD;
	hermes::skip_reply();
};

fn handle_de_fault(user: nullable *opaque) void = {
	let kind = user: *fault;
	*kind = fault::DE;
	hermes::skip_reply();
};

fn handle_xm_fault(user: nullable *opaque) void = {
	let kind = user: *fault;
	*kind = fault::XM;
	hermes::skip_reply();
};
