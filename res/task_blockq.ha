use arch;
use types;

// Returns a task from a reference to its intrusive link to the blocking queue.
fn blockq_get_task(link: *types::list) *task_state = {
	const ptr = link: uintptr;
	return (ptr - offset((null: *task_state).blockq_link)): *task_state;
};

// Blocks a task.
fn task_block(list: *types::list, task: *task_state) void = {
	const cpu = arch::getcpu();
	assert(cpu.task == &task.ctx, "task_block cannot block tasks other than caller");
	arch::set_deferred_return(task);

	const state = task_begin_state_change(task);
	defer task_end_state_change(task, state);

	assert(task.flags & task_flag::BLOCKED == 0);
	task.flags |= task_flag::BLOCKED;

	blockq_link(list, task);
};

// Unblocks a task.
fn task_unblock(list: *types::list, task: *task_state) void = {
	const state = task_begin_state_change(task);
	defer task_end_state_change(task, state);

	assert(task.flags & task_flag::BLOCKED != 0);
	task.flags &= ~task_flag::BLOCKED;

	blockq_unlink(list, task);
};

// Links a [[task]] to a blocking queue.
export fn blockq_link(list: *types::list, item: *task_state) void = {
	let link = &item.blockq_link;
	assert(!blockq_linked(item), "res::blockq_link: attempted to double link task");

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

	item.blockq = list;
};

// Unlinks a [[task]] from a blocking queue.
export fn blockq_unlink(list: *types::list, item: *task_state) void = {
	if (!blockq_linked(item)) {
		return;
	};

	let link = &item.blockq_link;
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
	item.blockq = null;
};

// Returns true if this task is linked to a blockq.
fn blockq_linked(item: *task_state) bool = {
	return item.blockq != null;
};
