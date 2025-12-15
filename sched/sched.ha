use arch;
use caps;
use errors::{errno};
use log;
use types;
use sync;

// Forward declaration
fn res::vspace_activate(cap: *caps::capability) (void | errno);

// Enters the next pending task, or idles, the current CPU.
export fn schedule() never = {
	let self = arch::getcpu();
	sync::acquire(&self.runq_lock);

	match (self.task) {
	case let ctx: *arch::context =>
		const task = ctx: *task;
		task_link(&self.runq, task);
		task.cpu = null;
	case null => void;
	};

	const next = match (self.runq.head) {
	case let next: *types::list =>
		yield task_list_get_task(next);
	case null =>
		sync::release(&self.runq_lock);
		idle();
	};

	task_unlink(&self.runq, next);
	assert(next.cpu == null);
	next.cpu = self;
	self.task = &next.ctx;
	res::vspace_activate(&next.vspace)!;
	sync::release(&self.runq_lock);
	arch::enter_user(&next.ctx);
};

// Idle the local CPU.
export fn idle() never = {
	log::println("TODO: Implement the idle task");
	for (true) void;
};
