use atomic;
use hermes;
use rt;
use test;
use time;
use uapi;
use uapi::{ctype};

@test fn task::preempt() void = {
	let word = 0u64;

	const task = test::task_init(&task_preempt, &word)!;
	defer test::task_finish(&task);

	// Configure task affinity to ensure preemption
	begin_preempt(&task);
	defer end_preempt();

	test::task_resume(&task)!;

	const deadline = time::add(time::now(), 1 * time::SECOND);
	for (atomic::loadu64(&word) == 0) {
		assert(time::compare(time::now(), deadline) < 0, "Timed out");
	};
};

fn task_preempt(task: uapi::caddr, user: nullable *opaque) void = {
	let word = user: *u64;
	atomic::addu64(word, 1);
};

@test fn task::destroy_self() void = {
	const task = test::task_init(&task_destroy_self)!;
	defer test::task_finish(&task);
	test::task_resume(&task)!;

	const deadline = time::add(time::now(), 1 * time::SECOND);
	for (rt::sys_ident(task.cap)! == ctype::TASK) {
		assert(time::compare(time::now(), deadline) < 0, "Timed out");
	};
};

fn task_destroy_self(task: uapi::caddr, user: nullable *opaque) void = {
	hermes::destroy(task)!;
	// TODO: Use thread-local storage to enable asserts to fail in secondary
	// threads (otherwise they longjmp into nonsense)
	abort();
};

@test fn task::suspend() void = {
	let word = 0u64;

	const task = test::task_init(&task_suspend, &word)!;
	defer test::task_finish(&task);

	// Set affinity so that hermes::schedule() will cause the tested task to
	// run for a time slice
	begin_preempt(&task);
	defer end_preempt();

	test::task_resume(&task)!;

	let word_now = atomic::loadu64(&word);
	hermes::schedule();
	assert(atomic::loadu64(&word) > word_now);

	// Assert that no progress is made while suspended
	test::task_suspend(&task)!;
	word_now = atomic::loadu64(&word);
	hermes::schedule();
	assert(atomic::loadu64(&word) == word_now);

	// And continues while resumed
	word_now = atomic::loadu64(&word);
	test::task_resume(&task)!;
	hermes::schedule();
	assert(atomic::loadu64(&word) > word_now);
};

fn task_suspend(task: uapi::caddr, user: nullable *opaque) void = {
	let word = user: *u64;
	for (true) {
		atomic::addu64(word, 1);
	};
};

@test fn task::smp() void = {
	if (!smp_available()) {
		test::skip();
	};

	let word = 0u64;

	const task = test::task_init(&task_smp, &word)!;
	defer test::task_finish(&task);

	// Set our task and the new task to different CPU affinities to ensure
	// that the task is scheduled on another CPU
	const cpu_us = rt::bootinfo.cpu_info[0].id;
	const cpu_them = rt::bootinfo.cpu_info[1].id;
	hermes::task_set_affinity(task.cap, cpu_them)!;
	hermes::task_set_affinity(uapi::INIT_CADDR_TASK, cpu_us)!;
	defer hermes::task_unset_affinity(uapi::INIT_CADDR_TASK)!;

	test::task_resume(&task)!;

	const deadline = time::add(time::now(), 1 * time::SECOND);
	for (atomic::loadu64(&word) == 0) {
		assert(time::compare(time::now(), deadline) < 0, "Timed out");
	};
};

fn task_smp(task: uapi::caddr, user: nullable *opaque) void = {
	let word = user: *u64;
	atomic::addu64(word, 1);
};

fn smp_available() bool = {
	return len(rt::bootinfo.cpu_info) > 1;
};

// Sets the specified task to have the same affinity as the init task, so that
// the scheduler will preempt both.
fn begin_preempt(task: *test::task) void = {
	const cpu = rt::bootinfo.cpu_info[0].id;
	hermes::task_set_affinity(task.cap, cpu)!;
	hermes::task_set_affinity(uapi::INIT_CADDR_TASK, cpu)!;
};

// Unsets the affinity of the init task.
fn end_preempt() void = {
	hermes::task_unset_affinity(uapi::INIT_CADDR_TASK)!;
};
