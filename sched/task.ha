use arch;
use caps;
use types;

// A schedulable task.
export type task = struct {
	ctx: arch::context,
	cpu: nullable *arch::cpu,
	vspace: caps::cslot,
	// CPU-local runq
	link: types::list,
};

// Returns a task from a reference to its intrusive task_list struct.
export fn task_list_get_task(link: *types::list) *task = {
	const ptr = link: uintptr;
	return (ptr - offset((null: *task).link)): *task;
};

// Links a [[task]] to a [[types::list]].
export fn task_link(list: *types::list, item: *task) void = {
	let link = &item.link;
	assert(link.prev == null && link.next == null,
		"sched::task_link: attempted to double link task");

	match (list.head) {
	case let next: *types::list =>
		assert(next.prev == null);
		link.next = next;
		next.prev = link;
		list.head = link;
	case null =>
		list.head = link;
		list.tail = link;
	};
};

// Unlinks a [[task]] from a [[types::list]].
export fn task_unlink(list: *types::list, item: *task) void = {
	let link = &item.link;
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
