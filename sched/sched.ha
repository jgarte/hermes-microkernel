use arch;
use atomic;
use caps;
use errors::{errno};
use types;
use sync;

// Forward declaration
fn res::vspace_activate(cap: *caps::capability) (void | errno);
fn res::task_can_schedule(task: *task) bool;

// Enters the next pending task from the runq, or idles if empty.
export fn schedule() never = {
	let local = arch::getcpu();
	sync::acquire(&local.runq_lock, "sched::schedule: local runq lock");
	atomic::storeu8(&local.interruptable, 1);

	match (arch::get_task(local)) {
	case let ctx: *arch::context =>
		const task = ctx: *task;
		if (res::task_can_schedule(task)) {
			runq_link(&local.runq, task);
		};
		arch::set_task(null);
	case null => void;
	};

	const next = match (local.runq.head) {
	case let next: *types::list =>
		atomic::storeu8(&local.idle, 0);
		yield runq_get_task(next);
	case null =>
		// Note: steal releases the local runq lock. If it finds a task
		// to steal, it re-acquires the lock.
		yield match (steal(local)) {
		case let t: *task =>
			yield t;
		case null =>
			atomic::storeu8(&local.idle, 1);
			arch::disable_preempt();
			arch::enter_user(&arch::idle_context, true);
		};
	};

	runq_unlink(&local.runq, next);
	arch::set_task(&next.ctx);

	if (local.runq.head != null) {
		arch::enable_preempt();
	} else {
		arch::disable_preempt();
	};

	sync::release(&local.runq_lock);

	assert(res::task_can_schedule(next));
	res::vspace_activate(&next.vspace)!;
	arch::enter_user(&next.ctx);
};

// Attempts to steal a task from another CPU.
fn steal(local: *arch::cpu) nullable *task = {
	// Release our own queue lock to prevent deadlocks
	sync::release(&local.runq_lock);

	for (let cpu &.. arch::cpus) {
		if (cpu == local) {
			continue;
		};

		sync::acquire(&cpu.runq_lock, "sched::steal: remote runq lock");
		defer sync::release(&cpu.runq_lock);

		match (cpu.runq.head) {
		case let next: *types::list =>
			const task = runq_get_task(next);
			// TODO: if the head has an affinity iterate through
			// tasks to see if any others don't
			if (task.affinity != null) {
				continue;
			};

			runq_unlink(&cpu.runq, task);
			sync::acquire(&local.runq_lock, "sched::steal: local runq lock");
			runq_link(&local.runq, task);
			task.cpu = local;
			return task;
		case null =>
			continue;
		};
	};

	return null;
};
