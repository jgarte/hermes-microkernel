use atomic;
use errors::{errno, ENOSYS, EWRONGTYPE, EDESTROYED};
use hermes;
use rt;
use test;
use time;
use uapi;
use uapi::{ctype};

type endpoint_test = struct {
	ep: uapi::caddr,
	word: u64,
	stored_reply: uapi::caddr,
};

const recv_handlers: [_]*opaque = [
	&simple_recv,
	&defer_reply,
];

fn simple_recv(
	user: *opaque,
	a1: u64,
	a2: u64,
	a3: u64,
	a4: u64,
	a5: u64,
) (u64, u64) = {
	assert(user == &simple_recv);
	assert(a1 == 0x4242);
	assert(a2 == 0xCAFE);
	assert(a3 == 0xBABE);
	assert(a4 == 0xDEAD);
	assert(a5 == 0xBEEF);
	return (1337, 42);
};

fn defer_reply(user: *endpoint_test) void = {
	_ = hermes::defer_reply(user.stored_reply);
	abort();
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
		...
	};

	const task = test::task_init(&endpoint_recv_nonblocking, &state)!;
	defer test::task_finish(&task);
	require_preempt(&task);
	test::task_resume(&task)!;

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
	hermes::schedule();
	hermes::recv(state.ep, recv_handlers, &simple_recv)!;
};

@test fn endpoint::send_nonblocking() void = {
	// Test code path where endpoint caller does not block (because a
	// receiver is waiting)
	const ep = test::memory_alloc(ctype::ENDPOINT)!;
	defer hermes::destroy(ep)!;

	const state = endpoint_test {
		ep = ep,
		word = 0u64,
		...
	};

	const task = test::task_init(&endpoint_send_nonblocking, &state)!;
	defer test::task_finish(&task);
	require_preempt(&task);
	test::task_resume(&task)!;

	for (atomic::loadu64(&state.word) == 0) {
		hermes::schedule();
	};

	hermes::schedule();

	const (r1, r2) = rt::sys_call(
		ep | (0 << 32u64),
		0x4242, 0xCAFE, 0xBABE, 0xDEAD, 0xBEEF);
	assert(r1 == 1337 && r2 == 42);

	for (atomic::loadu64(&state.word) != 0) {
		hermes::schedule();
	};
};

fn endpoint_send_nonblocking(task: uapi::caddr, user: nullable *opaque) void = {
	let state = user: *endpoint_test;
	atomic::storeu64(&state.word, 1);
	hermes::recv(state.ep, recv_handlers, &simple_recv)!;
	atomic::storeu64(&state.word, 0);
};

@test fn endpoint::multi_recv() void = {
	const ep = test::memory_alloc(ctype::ENDPOINT)!;
	defer hermes::destroy(ep)!;

	let state = endpoint_test {
		ep = ep,
		word = 0u64,
		...
	};

	let receivers: [4]test::task = [@undefined...];
	for (let i = 0u64; i < len(receivers): u64; i += 1) {
		state.word = i;
		receivers[i] = test::task_init(&endpoint_multi_recv, &state)!;
		test::task_resume(&receivers[i])!;

		for (atomic::loadu64(&state.word) != 0) {
			hermes::schedule();
		};
	};

	defer for (let recv &.. receivers) {
		test::task_finish(recv);
	};

	for (let i = 0z; i < len(receivers); i += 1) {
		const (r1, r2) = rt::sys_call(
			ep | (0 << 32u64),
			0x4242, 0xCAFE, 0xBABE, 0xDEAD, 0xBEEF);
		assert(r1 == 1337 && r2 == 42);
	};

	assert(atomic::loadu64(&state.word) == len(receivers): u64);
};

fn endpoint_multi_recv(task: uapi::caddr, user: nullable *opaque) void = {
	let state = user: *endpoint_test;
	const thread_id = atomic::loadu64(&state.word);
	atomic::storeu64(&state.word, 0);
	hermes::recv(state.ep, recv_handlers, &simple_recv)!;
	atomic::addu64(&state.word, 1u64);
};

@test fn endpoint::multi_send() void = {
	const ep = test::memory_alloc(ctype::ENDPOINT)!;
	defer hermes::destroy(ep)!;

	let state = endpoint_test {
		ep = ep,
		word = 0u64,
		...
	};

	let senders: [4]test::task = [@undefined...];
	for (let i = 0u64; i < len(senders): u64; i += 1) {
		state.word = i;
		senders[i] = test::task_init(&endpoint_multi_send, &state)!;
		test::task_resume(&senders[i])!;

		for (atomic::loadu64(&state.word) != 0) {
			hermes::schedule();
		};
	};

	defer for (let task &.. senders) {
		test::task_finish(task);
	};

	for (let i = 0z; i < len(senders); i += 1) {
		hermes::recv(state.ep, recv_handlers, &simple_recv)!;
	};

	time::spin(200 * time::MILLISECOND);

	assert(atomic::loadu64(&state.word) == len(senders): u64);
};

fn endpoint_multi_send(task: uapi::caddr, user: nullable *opaque) void = {
	let state = user: *endpoint_test;
	const thread_id = atomic::loadu64(&state.word);
	atomic::storeu64(&state.word, 0);
	const (r1, r2) = rt::sys_call(
		state.ep | (0 << 32u64),
		0x4242, 0xCAFE, 0xBABE, 0xDEAD, 0xBEEF);
	assert(r1 == 1337 && r2 == 42);
	atomic::addu64(&state.word, 1u64);
};

@test fn endpoint::destroy_recv() void = {
	const ep = test::memory_alloc(ctype::ENDPOINT)!;
	defer hermes::destroy(ep)!;

	const state = endpoint_test {
		ep = ep,
		word = 0u64,
		...
	};

	const task = test::task_init(&endpoint_destroy_recv, &state)!;
	test::task_resume(&task)!;

	for (atomic::loadu64(&state.word) == 0) {
		hermes::schedule();
	};

	time::spin(10 * time::MILLISECOND);
	test::task_finish(&task);
};

fn endpoint_destroy_recv(task: uapi::caddr, user: nullable *opaque) void = {
	let state = user: *endpoint_test;
	atomic::storeu64(&state.word, 1);
	hermes::recv(state.ep, [])!;
};

@test fn endpoint::destroy_call() void = {
	const ep = test::memory_alloc(ctype::ENDPOINT)!;
	defer hermes::destroy(ep)!;

	const state = endpoint_test {
		ep = ep,
		word = 0u64,
		...
	};

	const task = test::task_init(&endpoint_destroy_call, &state)!;
	test::task_resume(&task)!;

	for (atomic::loadu64(&state.word) == 0) {
		hermes::schedule();
	};

	time::spin(10 * time::MILLISECOND);
	test::task_finish(&task);
};

fn endpoint_destroy_call(task: uapi::caddr, user: nullable *opaque) void = {
	let state = user: *endpoint_test;
	atomic::storeu64(&state.word, 1);
	rt::sys_call(state.ep | (0 << 32u64));
};

@test fn endpoint::destroy() void = {
	const ep = test::memory_alloc(ctype::ENDPOINT)!;
	const state = endpoint_test {
		ep = ep,
		word = 0u64,
		...
	};

	const task = test::task_init(&endpoint_destroy, &state)!;
	defer test::task_finish(&task);
	test::task_resume(&task)!;

	for (atomic::loadu64(&state.word) == 0) {
		hermes::schedule();
	};

	time::spin(10 * time::MILLISECOND);

	hermes::destroy(ep)!;

	for (atomic::loadu64(&state.word) != 0) {
		hermes::schedule();
	};
};

fn endpoint_destroy(task: uapi::caddr, user: nullable *opaque) void = {
	let state = user: *endpoint_test;
	atomic::storeu64(&state.word, 1);
	assert(hermes::recv(state.ep, []) as errno == EDESTROYED);
	atomic::storeu64(&state.word, 0);
};

@test fn endpoint::store_reply() void = {
	const ep = test::memory_alloc(ctype::ENDPOINT)!;
	const state = endpoint_test {
		ep = ep,
		word = 0u64,
		stored_reply = test::capalloc(),
	};

	const task = test::task_init(&endpoint_store_reply, &state)!;
	defer test::task_finish(&task);
	test::task_resume(&task)!;

	const (r1, r2) = rt::sys_call(ep | (1 << 32u64));
	assert(r1 == 1337 && r2 == 42);
};

fn endpoint_store_reply(task: uapi::caddr, user: nullable *opaque) void = {
	let state = user: *endpoint_test;
	hermes::recv(state.ep, recv_handlers, state)!;
	hermes::reply(state.stored_reply, 1337, 42)!;
};
