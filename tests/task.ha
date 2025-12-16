use atomic;
use atomic::{memorder};
use hermes;
use test;
use uapi;

@test fn task::preempt() void = {
	let word = 0u64;

	const task = test::task_init(&task_preempt, &word)!;
	defer test::task_finish(&task);
	test::task_resume(&task)!;

	for (atomic::loadu64(&word, memorder::SEQ_CST) == 0) {
		hermes::schedule();
	};
};

fn task_preempt(task: uapi::caddr, user: nullable *opaque) void = {
	let word = user: *u64;
	atomic::addu64(word, 1, memorder::SEQ_CST);
};
