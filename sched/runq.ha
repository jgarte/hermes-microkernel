use arch;
use sync;

// Resumes a task, assigning it the most suitable CPU's run queue. The task need
// not have been started in the first place ("start" and "resume" are not
// separate concepts).
export fn resume(task: *task) void = {
	// TODO: Select an idle CPU
	const cpu = arch::getcpu();
	sync::acquire(&cpu.runq_lock);
	defer sync::release(&cpu.runq_lock);
	task_link(&cpu.runq, task);
	task.cpu = cpu;
};

// Suspends a task, removing it from the run queue.
export fn suspend(task: *task) void = {
	if (task.cpu == null) {
		return;
	};

	const cpu = task.cpu as *arch::cpu;
	sync::acquire(&cpu.runq_lock);
	defer sync::release(&cpu.runq_lock);
	task_unlink(&cpu.runq, task);

	// If we're currently executing this task, remove it from the CPU so
	// that it does not re-enter the runq when schedule swaps it out.
	if (cpu.task == &task.ctx) {
		cpu.task = null;
	};
};
