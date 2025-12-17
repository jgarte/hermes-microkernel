use atomic;
use hermes;
use rt;
use test;
use time;
use uapi;
use uapi::{ctype};
use log;

def MAX_PROC = 64;

@test fn task::preempt() void = {
	let word = 0u64;

	const task = test::task_init(&task_preempt, &word)!;
	defer test::task_finish(&task);

	// Configure task affinity to ensure preemption
	require_preempt(&task);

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
	require_preempt(&task);

	test::task_resume(&task)!;

	let word_now = atomic::loadu64(&word);
	const deadline = time::add(time::now(), 1 * time::SECOND);
	for (atomic::loadu64(&word) <= word_now) {
		hermes::schedule();
		assert(time::compare(time::now(), deadline) < 0, "Timed out");
	};
	assert(atomic::loadu64(&word) > word_now);

	// Assert that no progress is made while suspended
	test::task_suspend(&task)!;
	word_now = atomic::loadu64(&word);
	hermes::schedule();
	assert(atomic::loadu64(&word) == word_now);

	// And continues while resumed
	word_now = atomic::loadu64(&word);
	test::task_resume(&task)!;
	const deadline = time::add(time::now(), 1 * time::SECOND);
	for (atomic::loadu64(&word) <= word_now) {
		hermes::schedule();
		assert(time::compare(time::now(), deadline) < 0, "Timed out");
	};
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

@test fn task::smp_all_cpus() void = {
	if (!smp_available()) {
		test::skip();
	};

	let nproc = len(rt::bootinfo.cpu_info);
	if (nproc > MAX_PROC) {
		nproc = MAX_PROC;
	};

	// Run tasks equal to the number of CPUs
	let tasks: [MAX_PROC]test::task = [@undefined...];
	let tasks = tasks[..nproc - 1];
	run_tasks(nproc, tasks);
};

@test fn task::smp_all_cpus_preempt() void = {
	if (!smp_available()) {
		test::skip();
	};

	let nproc = len(rt::bootinfo.cpu_info);
	if (nproc > MAX_PROC) {
		nproc = MAX_PROC;
	};
	let ntask = nproc * 4;
	if (ntask > MAX_PROC) {
		ntask = MAX_PROC;
	};

	// Run more tasks than there are CPUs, such that all CPUs will be
	// preempting tasks
	let tasks: [MAX_PROC]test::task = [@undefined...];
	let tasks = tasks[..ntask];
	run_tasks(nproc, tasks);
};

fn run_tasks(nproc: size, tasks: []test::task) void = {
	let init_stats: [MAX_PROC]uapi::cpu_stat = [@undefined...];
	let init_stats = init_stats[..nproc];
	let fini_stats: [MAX_PROC]uapi::cpu_stat = [@undefined...];
	let fini_stats = fini_stats[..nproc];

	// Collect initial stats
	collect_stats(init_stats);

	let ntask = 0u32;

	for (let task &.. tasks) {
		*task = test::task_init(&smp_all_cpu, &ntask)!;
		test::task_resume(task)!;
	};

	time::spin(100 * time::MILLISECOND);

	for (let task &.. tasks) {
		test::task_finish(task);
	};

	assert(ntask == len(tasks), "Not all tasks were scheduled");

	// Collect final stats
	collect_stats(fini_stats);
	for (let i = 0z; i < len(fini_stats); i += 1) {
		// Assert that every core spent some time on user tasks
		//
		// We could test later that it's somewhat fair
		assert(init_stats[i].user < fini_stats[i].user,
			"Not all CPUs scheduled user time slices");
	};
};

fn smp_all_cpu(task: uapi::caddr, user: nullable *opaque) void = {
	let ntask = user: *u32;
	atomic::addu32(ntask, 1);
	// Spin for no more than half a second and then suspend the task in case
	// the init task aborts without cleaning us up.
	time::spin(500 * time::MILLISECOND);
};

@test fn task::smp_steal() void = {
	if (!smp_available()) {
		test::skip();
	};

	assert_aps_idle();

	// 1. Spin up two tasks with different affinities, let them start up
	// 2. Unset the affinity of task A
	// 3. Suspend task B
	// 4. Observe task A migrating to CPU B

	let word_a = 0u64, word_b = 0u64;
	const task_a = test::task_init(&task_steal, &word_a)!;
	const task_b = test::task_init(&task_steal, &word_b)!;
	defer test::task_finish(&task_a);
	defer test::task_finish(&task_b);

	const cpu_a = rt::bootinfo.cpu_info[0].id;
	const cpu_b = rt::bootinfo.cpu_info[1].id;
	hermes::task_set_affinity(task_a.cap, cpu_a)!;
	hermes::task_set_affinity(task_b.cap, cpu_b)!;

	test::task_resume(&task_a)!;
	test::task_resume(&task_b)!;

	// Wait for tasks to start up
	const deadline = time::add(time::now(), 1 * time::SECOND);
	for (atomic::loadu64(&word_a) == 0) {
		assert(time::compare(time::now(), deadline) < 0, "Timed out");
	};
	for (atomic::loadu64(&word_b) == 0) {
		assert(time::compare(time::now(), deadline) < 0, "Timed out");
	};

	hermes::task_unset_affinity(task_a.cap)!;
	test::task_suspend(&task_b)!;

	// Wait for task B to finish suspending
	// XXX: Should task_suspend block until the task is actually stopped?
	time::spin(50 * time::MILLISECOND);

	let init_stat = uapi::cpu_stat { ... };
	hermes::cpu_stat(cpu_b, &init_stat)!;

	// Let the task run for a while
	time::spin(100 * time::MILLISECOND);

	let fini_stat = uapi::cpu_stat { ... };
	hermes::cpu_stat(cpu_b, &fini_stat)!;

	assert(init_stat.user < fini_stat.user,
		"Task was not migrated to idle CPU");
};

fn task_steal(task: uapi::caddr, user: nullable *opaque) void = {
	let word = user: *u64;
	atomic::storeu64(word, 1);
	time::spin(1 * time::SECOND);
};

fn smp_available() bool = {
	return len(rt::bootinfo.cpu_info) > 1;
};

fn collect_stats(stat: []uapi::cpu_stat) void = {
	for (let i = 0z; i < len(stat); i += 1) {
		const cpu_id = rt::bootinfo.cpu_info[i].id;
		hermes::cpu_stat(cpu_id, &stat[i])!;
	};
};

fn assert_aps_idle() void = {
	// Note: init always runs on the BP, CPU 0
	let nproc = len(rt::bootinfo.cpu_info);
	if (nproc > MAX_PROC) {
		nproc = MAX_PROC;
	};

	let init_stat: [MAX_PROC]uapi::cpu_stat = [@undefined...];
	let init_stat = init_stat[..nproc];
	let fini_stat: [MAX_PROC]uapi::cpu_stat = [@undefined...];
	let fini_stat = fini_stat[..nproc];

	for (let i = 1z; i < nproc; i += 1) {
		hermes::cpu_stat(rt::bootinfo.cpu_info[i].id, &init_stat[i])!;
	};

	time::spin(100 * time::MILLISECOND);

	for (let i = 1z; i < nproc; i += 1) {
		hermes::cpu_stat(rt::bootinfo.cpu_info[i].id, &fini_stat[i])!;
		if (init_stat[i].user != fini_stat[i].user) {
			log::printfln("AP {} is running", rt::bootinfo.cpu_info[i].id);
		};
		assert(init_stat[i].user == fini_stat[i].user,
			"AP expected to be idle is running");
	};
};

// Sets the specified task to have the same affinity as the init task, so that
// the scheduler will preempt both.
fn require_preempt(task: *test::task) void = {
	const cpu = rt::bootinfo.cpu_info[0].id;
	hermes::task_set_affinity(task.cap, cpu)!;
};
