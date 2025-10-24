use arch;
use caps;
use errors::{errno};
use log;
use types;

// Forward declaration
fn res::vspace_activate(cap: *caps::capability) (void | errno);

// Enters the next pending task, or idles, the current CPU.
export fn schedule() never = {
	let self = arch::getcpu();

	const next = match (self.runq.head) {
	case let next: *types::list =>
		yield task_list_get_task(next);
	case null =>
		idle();
	};

	task_unlink(&self.runq, next);
	assert(next.cpu == null);
	next.cpu = self;
	self.task = &next.ctx;
	res::vspace_activate(&next.vspace)!;
	arch::enter_user(&next.ctx);
};

// Idle the local CPU.
export fn idle() never = {
	log::println("TODO: Implement the idle task");
	for (true) void;
};
