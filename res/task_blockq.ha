use arch;
use types;
use sync;

export type blockq = struct {
	types::list,
	lock: sync::spinlock,
};

// Returns a task from a reference to its intrusive link to the blocking queue.
fn blockq_get_task(link: *types::list) *task_state = {
	const ptr = link: uintptr;
	return (ptr - offset((null: *task_state).blockq_link)): *task_state;
};

// Blocks a task. The caller must hold the blockq lock.
fn task_block(queue: *blockq, task: *task_state) void = {
	const cpu = arch::getcpu();
	assert(arch::get_task(cpu) == &task.ctx,
		"task_block cannot block tasks other than caller");
	if (task.flags & task_flag::FAULTED == 0) {
		arch::set_deferred_return();
	};

	const state = task_begin_state_change(task);
	defer task_end_state_change(task, state);

	assert(task.flags & task_flag::BLOCKED == 0);
	task.flags |= task_flag::BLOCKED;

	blockq_link(queue, task);
};

// Unblocks a task. The caller must hold the blockq lock.
fn task_unblock(queue: *blockq, task: *task_state) void = {
	const state = task_begin_state_change(task);
	defer task_end_state_change(task, state);

	assert(task.flags & task_flag::BLOCKED != 0);
	task.flags &= ~task_flag::BLOCKED;

	blockq_unlink(queue, task);
};

// Links a [[task]] to a blocking queue. The caller must hold the blockq lock.
export fn blockq_link(queue: *blockq, item: *task_state) void = {
	let link = &item.blockq_link;
	assert(!blockq_linked(item), "res::blockq_link: attempted to double link task");

	match (queue.tail) {
	case let prev: *types::list =>
		assert(prev.next == null);
		link.prev = prev;
		prev.next = link;
		queue.tail = link;
	case null =>
		assert(queue.head == null);
		queue.head = link;
		queue.tail = link;
	};

	item.blockq = queue;
};

// Unlinks a [[task]] from a blocking queue. The caller must hold the blockq
// lock.
export fn blockq_unlink(queue: *blockq, item: *task_state) void = {
	if (!blockq_linked(item)) {
		return;
	};

	let link = &item.blockq_link;
	match (link.prev) {
	case let prev: *types::list =>
		prev.next = link.next;
	case null =>
		queue.head = link.next;
	};

	match (link.next) {
	case let next: *types::list =>
		next.prev = link.prev;
	case null =>
		queue.tail = link.prev;
	};

	link.prev = null;
	link.next = null;
	item.blockq = null;
};

// Returns true if this task is linked to a blockq.
fn blockq_linked(item: *task_state) bool = {
	return item.blockq != null;
};
