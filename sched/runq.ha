use arch;

// XXX: For now this just assigns tasks to the local CPU
// This is a bit primitive, we should improve on it a bit

// Resumes a task, assigning it the most suitable CPU's run queue. The task need
// not have been started in the first place ("start" and "resume" are not
// separate concepts).
export fn resume(task: *task) void = {
	assert(task.cpu == null, "sched::resume: task is already scheduled");
	const cpu = arch::getcpu();
	task_link(&cpu.runq, task);
};

// Suspends a task, removing it from the run queue.
export fn suspend(task: *task) void = {
	assert(task.cpu != null, "sched::suspend: task is not running");
	const cpu = arch::getcpu();
	task_unlink(&cpu.runq, task);
};
