use arch;
use caps;
use types;

// A schedulable task.
export type task = struct {
	ctx: arch::context,
	// The CPU to which this task is assigned. Either the CPU on which it is
	// currently executing (during syscalls), or the CPU on whose runq this
	// task appears.
	cpu: nullable *arch::cpu,
	affinity: nullable *arch::cpu,
	vspace: caps::cslot,
	// CPU-local runq
	runq_link: types::list,
};

// Returns a task from a reference to its intrusive link to the run queue.
export fn runq_get_task(link: *types::list) *task = {
	const ptr = link: uintptr;
	return (ptr - offset((null: *task).runq_link)): *task;
};

// Links a [[task]] to a [[types::list]]. Caller must hold the runq lock.
export fn runq_link(list: *types::list, item: *task) void = {
	let link = &item.runq_link;
	assert(link.prev == null && link.next == null,
		"sched::runq_link: attempted to double link task");

	match (list.tail) {
	case let prev: *types::list =>
		assert(prev.next == null);
		link.prev = prev;
		prev.next = link;
		list.tail = link;
	case null =>
		assert(list.head == null);
		list.head = link;
		list.tail = link;
	};
};

// Unlinks a [[task]] from a [[types::list]]. Caller must hold the runq lock.
export fn runq_unlink(list: *types::list, item: *task) void = {
	if (!runq_linked(list, item)) {
		return;
	};

	let link = &item.runq_link;
	match (link.prev) {
	case let prev: *types::list =>
		prev.next = link.next;
	case null =>
		list.head = link.next;
	};

	match (link.next) {
	case let next: *types::list =>
		next.prev = link.prev;
	case null =>
		list.tail = link.prev;
	};

	link.prev = null;
	link.next = null;
};

// Returns true if this task is linked to a runq.
fn runq_linked(list: *types::list, item: *task) bool = {
	let link = &item.runq_link;
	return (link.prev != null || list.head == link) ||
			(link.next != null || list.tail == link);
};
