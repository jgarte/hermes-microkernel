use arch;
use atomic;
use caps;
use errors::{errno};
use log;
use types;
use sync;

// Forward declaration
fn res::vspace_activate(cap: *caps::capability) (void | errno);

// Enters the next pending task from the runq, or idles if empty.
export fn schedule() never = {
	let self = arch::getcpu();
	sync::acquire(&self.runq_lock);

	match (self.task) {
	case let ctx: *arch::context =>
		const task = ctx: *task;
		task_link(&self.runq, task);
	case null => void;
	};

	const next = match (self.runq.head) {
	case let next: *types::list =>
		atomic::storeu8(&self.idle, 0);
		yield task_list_get_task(next);
	case null =>
		atomic::storeu8(&self.idle, 1);
		sync::release(&self.runq_lock);
		arch::enter_user(&arch::idle_context, true);
	};

	task_unlink(&self.runq, next);
	sync::release(&self.runq_lock);

	self.task = &next.ctx;
	res::vspace_activate(&next.vspace)!;
	arch::enter_user(&next.ctx);
};
