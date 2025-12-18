use arch;
use atomic;
use caps;
use errors::{errno, EINVALID};
use mmu;
use sync;
use types;
use uapi::{ctype};

export type notification = struct {
	caps::capability,
	state: *note_state,
};

static assert(size(notification) <= size(caps::cslot));

export type note_state = struct {
	lock: sync::spinlock,
	waitq: types::list,
	word: u32,
	high: u8,
};

// Initializes a new notification capability.
export fn notification_init(
	cslot: *caps::cslot,
	mem: *caps::capability,
) (*caps::capability | errno) = {
	let state = memory_alloc(mem, 1)?;
	let state = mmu::phys_tokernel(state): *note_state;
	state.lock = sync::SPINLOCK_INIT;

	let cslot = cslot: *notification;
	*cslot = notification {
		header = ctype::NOTIFICATION,
		state = state,
	};
	return cslot;
};

// Signals a notification capability.
export fn notification_signal(
	cap: *caps::capability,
	word: u32,
) (void | errno) = {
	let note = note_open(cap)?;

	if (!atomic::casu8(&note.high, 0, 1)) {
		// No action required if the notification was already signalled
		return;
	};

	atomic::oru32(&note.word, word);
	note_deliver(note);
};

// Waits for a notification to be signalled.
export fn notification_wait(cap: *caps::capability) (u32 | errno) = {
	let note = note_open(cap)?;

	const word = atomic::loadu32(&note.word);
	if (atomic::casu8(&note.high, 1, 0)) {
		atomic::storeu32(&note.word, 0);
		return word;
	};

	const self = arch::getcpu().task: *task_state;
	task_block(&note.waitq, self);
	return 0u32;
};

fn note_deliver(note: *note_state) void = {
	sync::acquire(&note.lock);
	defer sync::release(&note.lock);

	// TODO: Unblock all waiters
	const task = match (note.waitq.head) {
	case let next: *types::list =>
		yield blockq_get_task(next);
	case null =>
		return; // nothing to do
	};

	arch::set_abi_return(task, note.word: u64);
	task_unblock(&note.waitq, task);
	note.word = 0;
	note.high = 0;
};

fn note_open(cap: *caps::capability) (*note_state | errno) = {
	if (!caps::istype(cap, ctype::NOTIFICATION)) {
		return EINVALID;
	};
	return (cap: *notification).state;
};
