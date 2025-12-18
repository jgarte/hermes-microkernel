use atomic;
use errors;
use errors::{errno};
use hermes;
use test;
use time;
use uapi;
use uapi::{ctype};

type note_test = struct {
	note: uapi::caddr,
	word: u64,
};

@test fn note::signal() void = {
	const note = test::memory_alloc(ctype::NOTIFICATION)!;
	defer hermes::destroy(note)!;

	let state = note_test {
		note = note,
		word = 0u64,
	};

	const task = test::task_init(&note_signal, &state)!;
	defer test::task_finish(&task);
	require_preempt(&task);
	test::task_resume(&task)!;

	hermes::schedule();
	hermes::signal(note, 1337)!;

	const deadline = time::add(time::now(), 1 * time::SECOND);
	for (atomic::loadu64(&state.word) == 0) {
		assert(time::compare(time::now(), deadline) < 0, "Timed out");
	};
};

fn note_signal(task: uapi::caddr, user: nullable *opaque) void = {
	let state = user: *note_test;
	// Will block
	const word = hermes::wait(state.note)!;
	assert(word == 1337);
	atomic::storeu64(&state.word, 1);
};

@test fn note::wait_ready() void = {
	const note = test::memory_alloc(ctype::NOTIFICATION)!;
	defer hermes::destroy(note)!;

	let state = note_test {
		note = note,
		word = 0u64,
	};

	const task = test::task_init(&note_wait_ready, &state)!;
	defer test::task_finish(&task);
	require_preempt(&task);

	// This tests the code path where SYS_wait is called on a notification
	// which is already ready to deliver, which should not block. The
	// difference is not observable from userspace.
	hermes::signal(note, 0x42 << 8)!;
	hermes::signal(note, 0x42)!;

	test::task_resume(&task)!;

	const deadline = time::add(time::now(), 1 * time::SECOND);
	for (atomic::loadu64(&state.word) == 0) {
		assert(time::compare(time::now(), deadline) < 0, "Timed out");
	};
};

fn note_wait_ready(task: uapi::caddr, user: nullable *opaque) void = {
	let state = user: *note_test;
	const word = hermes::wait(state.note)!;
	assert(word == 0x4242);
	atomic::storeu64(&state.word, 1);
};

@test fn note::signal_many() void = {
	const note = test::memory_alloc(ctype::NOTIFICATION)!;
	defer hermes::destroy(note)!;

	def NTASK = 8u64;
	let waiters: [NTASK]test::task = [@undefined...];
	let state = note_test {
		note = note,
		word = 0u64,
	};
	for (let waiter &.. waiters) {
		*waiter = test::task_init(&note_signal_many, &state)!;
		test::task_resume(waiter)!;
	};
	defer for (let waiter &.. waiters) {
		test::task_finish(waiter);
	};

	const deadline = time::add(time::now(), 1 * time::SECOND);
	for (atomic::loadu64(&state.word) < NTASK) {
		assert(time::compare(time::now(), deadline) < 0, "Timed out");
		hermes::schedule();
	};

	atomic::storeu64(&state.word, 0);
	hermes::signal(note, 1337)!;
	hermes::schedule();

	const deadline = time::add(time::now(), 1 * time::SECOND);
	for (atomic::loadu64(&state.word) < NTASK) {
		assert(time::compare(time::now(), deadline) < 0, "Timed out");
		hermes::schedule();
	};
};

fn note_signal_many(task: uapi::caddr, user: nullable *opaque) void = {
	let state = user: *note_test;
	atomic::addu64(&state.word, 1);
	const word = hermes::wait(state.note)!;
	assert(word == 1337);
	atomic::addu64(&state.word, 1);
};

@test fn note::destroy_waiter() void = {
	const note = test::memory_alloc(ctype::NOTIFICATION)!;
	defer hermes::destroy(note)!;

	let state = note_test {
		note = note,
		word = 0u64,
	};

	const task = test::task_init(&note_destroy_waiter, &state)!;
	defer test::task_finish(&task);
	require_preempt(&task);
	test::task_resume(&task)!;

	const deadline = time::add(time::now(), 1 * time::SECOND);
	for (atomic::loadu64(&state.word) == 0) {
		assert(time::compare(time::now(), deadline) < 0, "Timed out");
		hermes::schedule();
	};

	// Give it one more time slice in case it was interrupted between
	// setting state.word and calling hermes::wait
	hermes::schedule();

	hermes::destroy(task.cap)!;

	// Signalling the notification now should not cause anything to crap out
	hermes::signal(note)!;
};

fn note_destroy_waiter(task: uapi::caddr, user: nullable *opaque) void = {
	let state = user: *note_test;
	atomic::storeu64(&state.word, 1);
	hermes::wait(state.note)!;
	abort("Unreachable");
};
