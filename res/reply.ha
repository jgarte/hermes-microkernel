use arch;
use caps;
use errors::{errno, EWRONGTYPE};
use uapi::{ctype};

export type reply = struct {
	caps::capability,
	task: *task_state,
	fault: bool,
};

static assert(size(reply) <= size(caps::cslot));

// Initializes a reply capability which will unblock the specified task when
// invoked.
export fn reply_init(
	cslot: *caps::cslot,
	task: *task_state,
	fault: bool = false,
) *caps::capability = {
	assert(task.flags & task_flag::BLOCKED != 0);
	assert(task.reply_waiting == null);

	let cslot = cslot: *reply;
	*cslot = reply {
		header = ctype::REPLY,
		task = task,
		fault = fault,
	};
	task.reply_waiting = cslot;
	return cslot;
};

// Disposes of all reply capabilities associated with this task.
export fn reply_finish(task: *task_state) void = {
	match (task.reply_waiting) {
	case let r: *reply =>
		r.header = ctype::NULL;
	case null =>
		void;
	};
	task.reply_waiting = null;
};

// Invokes a reply capability, unblocking the thread in question.
export fn reply_invoke(
	cap: *caps::capability,
	r1: u64,
	r2: u64,
) (void | errno) = {
	const reply = reply_open(cap)?;
	const is_fault = reply.fault;
	const task = reply.task;
	reply_finish(task);

	const state = task_begin_state_change(task);
	defer task_end_state_change(task, state);

	assert(task.flags & task_flag::BLOCKED != 0);
	task.flags &= ~task_flag::BLOCKED;

	if (!is_fault) {
		arch::set_abi_return(&task.ctx, r1, r2);
	};
};

fn reply_open(cap: *caps::capability) (*reply | errno) = {
	if (!caps::istype(cap, ctype::REPLY)) {
		return EWRONGTYPE;
	};
	return cap: *reply;
};

export const reply_ctable = caps::ctable {
	destroy = &reply_destroy,
	move = &reply_move,
	copy = null,
};

fn reply_destroy(cap: *caps::capability) (void | errno) = {
	const reply = reply_open(cap)!;
	const task = reply.task;
	reply_finish(task);

	const state = task_begin_state_change(task);
	defer task_end_state_change(task, state);

	task.flags &= ~task_flag::BLOCKED;
	task.flags |= task_flag::SUSPENDED;
};

fn reply_move(dest: *caps::cslot, src: *caps::cslot) void = {
	let src = reply_open(src)!;
	let dest = dest: *reply;
	*dest = *src;
	dest.task.reply_waiting = dest;
	src.header = ctype::NULL;
};
