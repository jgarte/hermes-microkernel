use arch;
use arch::dev;
use atomic;
use rand;
use sync;
use time;

let rng: rand::random = 0;

// Initializes the scheduler.
export fn scheduler_init() void = {
	rng = time::get_rate() ^ time::get_ticks();
};

// Resumes a task, assigning it the most suitable CPU's run queue. The task need
// not have been started in the first place ("start" and "resume" are not
// separate concepts).
export fn resume(task: *task) void = {
	const local_cpu = arch::getcpu();

	// Note: once a CPU is selected it is immediately set to non-idle, even
	// before it starts running this task, so that it does not get assigned
	// additional work opportunistically

	const cpu = match (task.affinity) {
	case let cpu: *arch::cpu =>
		atomic::storeu8(&cpu.idle, 0);
		yield cpu;
	case null =>
		// Choose an idle CPU, if one is available, or choose at random
		const cpu = for (let cpu &.. arch::cpus) {
			const idle = atomic::casu8(&cpu.idle, 1, 0);
			if (idle) {
				break cpu;
			};
		} else {
			const rand = rand::u32n(&rng, len(arch::cpus): u32);
			const cpu = &arch::cpus[rand];
			atomic::storeu8(&cpu.idle, 0);
			yield cpu;
		};
		yield cpu;
	};

	sync::acquire(&cpu.runq_lock, "sched::resume: cpu.runq_lock");
	runq_link(&cpu.runq, task);
	task.cpu = cpu;
	sync::release(&cpu.runq_lock);

	if (cpu != local_cpu) {
		arch::ipi_schedule(cpu);
	} else {
		arch::enable_preempt();
	};
};

// Suspends a task, removing it from the run queue.
export fn suspend(task: *task) void = {
	if (task.cpu == null) {
		return;
	};

	const cpu = task.cpu as *arch::cpu;
	sync::acquire(&cpu.runq_lock, "sched::suspend: cpu.runq_lock");
	defer sync::release(&cpu.runq_lock);
	runq_unlink(&cpu.runq, task);

	// If we're currently executing this task, remove it from the CPU so
	// that it does not re-enter the runq when schedule swaps it out.
	if (arch::get_task(cpu) == &task.ctx) {
		arch::set_task(null);
	};
};
