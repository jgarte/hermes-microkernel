use atomic;
use hermes;
use rt;
use test;
use time;
use uapi;

@test fn task::preempt() void = {
	let word = 0u64;

	const task = test::task_init(&task_preempt, &word)!;
	defer test::task_finish(&task);

	// Set our task and the new task to the same CPU affinity to ensure that
	// the task is preempted
	const cpu = rt::bootinfo.cpu_info[0].id;
	hermes::task_set_affinity(task.cap, cpu)!;
	hermes::task_set_affinity(uapi::INIT_CADDR_TASK, cpu)!;
	defer hermes::task_unset_affinity(uapi::INIT_CADDR_TASK)!;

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
