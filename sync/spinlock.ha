use atomic;
use debug;
use time;

export type spinlock = struct {
	ticket: u64,
	turn: u64,
	x: u64, // TODO: Why the fuck does this need to be here
	held: u64,
};

// Initializes a new [[spinlock]].
export def SPINLOCK_INIT = spinlock { ... };

// Forward declaration
fn log::print_debug(items: (str | u64)...) void;

// Acquires a [[spinlock]].
export fn acquire(lock: *spinlock, frames: uint = 1) void = {
	let fp = debug::walk();
	for (frames > 0; frames -= 1) {
		fp = debug::next(fp) as debug::stackframe;
	};
	const caller = debug::frame_pc(fp);

	const held = atomic::loadu64(&lock.held);
	const ticket = atomic::addu64(&lock.ticket, 1) - 1;

	let deadlock = false;
	const deadline = time::get_ticks() + time::get_rate();
	for (let i = 0z; lock.turn != ticket; i += 1) {
		if (time::get_ticks() > deadline && !deadlock) {
			log::print_debug("Warning: potential deadlock detected, lock held by",
				held, "is wanted by", caller);
			deadlock = true;
		};
	};

	atomic::storeu64(&lock.held, caller);
};

// Releases a [[spinlock]].
export fn release(lock: *spinlock) void = {
	atomic::storeu64(&lock.held, 0);
	atomic::addu64(&lock.turn, 1);
};
