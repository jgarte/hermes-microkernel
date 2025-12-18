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
	const word = hermes::wait(state.note)!;
	assert(word == 1337);
	atomic::storeu64(&state.word, 1);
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
