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
	waitq: blockq,
	word: u64,
	high: u8,
};

// Initializes a new notification capability.
export fn notification_init(
	cslot: *caps::cslot,
	mem: *caps::capability,
) (*caps::capability | errno) = {
	let state = memory_alloc(mem, 1)?;
	let state = mmu::phys_tokernel(state): *note_state;
	state.waitq.lock = sync::SPINLOCK_INIT;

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
	word: u64,
) (void | errno) = {
	let note = note_open(cap)?;
	word = atomic::oru64(&note.word, word);

	if (!atomic::casu8(&note.high, 0, 1)) {
		// No action required if the notification was already signalled
		return;
	};

	note_deliver(note, word);
};

// Waits for a notification to be signalled.
export fn notification_wait(cap: *caps::capability) (u64 | errno) = {
	let note = note_open(cap)?;

	const word = atomic::loadu64(&note.word);
	if (atomic::casu8(&note.high, 1, 0)) {
		atomic::storeu64(&note.word, 0);
		return word;
	};

	sync::acquire(&note.waitq.lock, "notification_wait: note.waitq.lock");
	defer sync::release(&note.waitq.lock);

	const self = arch::getcpu().task: *task_state;
	task_block(&note.waitq, self);
	return 0u64;
};

fn note_deliver(note: *note_state, word: u64) void = {
	sync::acquire(&note.waitq.lock, "note_deliver: note.waitq.lock");
	defer sync::release(&note.waitq.lock);

	// Don't deliver the notification if there are no waiters
	if (note.waitq.head == null) {
		return;
	};

	for (note.waitq.head != null) {
		const task = blockq_get_task(note.waitq.head: *types::list);
		arch::set_abi_return(task, word);
		task_unblock(&note.waitq, task);
	};

	note.word = 0;
	note.high = 0;
};

fn note_open(cap: *caps::capability) (*note_state | errno) = {
	if (!caps::istype(cap, ctype::NOTIFICATION)) {
		return EINVALID;
	};
	return (cap: *notification).state;
};

export const note_ctable = caps::ctable {
	destroy = &note_destroy,
	copy = &note_copy,
	move = &caps::move_generic,
};

fn note_destroy(cap: *caps::capability) (void | errno) = {
	const note = cap: *notification;

	const phys = mmu::kernel_tophys(note.state);
	const mem = memory_from_phys(phys);
	const mem = memory_lock(mem);
	defer memory_unlock(mem);

	memory_unref(mem, phys);
};

fn note_copy(dest: *caps::cslot, src: const *caps::capability) (void | errno) = {
	const src = src: *notification;
	const phys = mmu::kernel_tophys(src.state);
	memory_ref(phys)?;
	return caps::copy_generic(dest, src);
};
