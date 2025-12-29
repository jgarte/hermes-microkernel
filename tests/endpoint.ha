use atomic;
use errors::{errno, ENOSYS, EWRONGTYPE};
use hermes;
use rt;
use test;
use uapi;
use uapi::{ctype};
use log;

type endpoint_test = struct {
	ep: uapi::caddr,
	word: u64,
};

@test fn endpoint::recv_error() void = {
	assert(hermes::recv(uapi::INIT_CADDR_VSPACE, []) as errno == EWRONGTYPE);
};

@test fn endpoint::recv_nonblocking() void = {
	// Test code path where endpoint receiver does not block (because a
	// caller is waiting)
	const ep = test::memory_alloc(ctype::ENDPOINT)!;
	defer hermes::destroy(ep)!;

	const state = endpoint_test {
		ep = ep,
		word = 0u64,
	};

	const task = test::task_init(&endpoint_recv_nonblocking, &state)!;
	defer test::task_finish(&task);
	require_preempt(&task);
	test::task_resume(&task)!;

	assert(rt::sys_ident(ep)! == ctype::ENDPOINT);

	atomic::storeu64(&state.word, 1);
	const (r1, r2) = rt::sys_call(
		ep | (0 << 32u64),
		0x4242, 0xCAFE, 0xBABE, 0xDEAD, 0xBEEF);
	assert(r1 == 1337 && r2 == 42);
};

fn endpoint_recv_nonblocking(task: uapi::caddr, user: nullable *opaque) void = {
	let state = user: *endpoint_test;
	for (atomic::loadu64(&state.word) == 0) {
		hermes::schedule();
	};
	hermes::recv(state.ep, [
		&handle_recv_nonblocking,
	])!;
};

fn handle_recv_nonblocking(user: u64, a1: u64, a2: u64, a3: u64, a4: u64, a5: u64) (u64, u64) = {
	assert(user == 0 << 32u64);
	assert(a1 == 0x4242);
	assert(a2 == 0xCAFE);
	assert(a3 == 0xBABE);
	assert(a4 == 0xDEAD);
	assert(a5 == 0xBEEF);
	return (1337, 42);
};
