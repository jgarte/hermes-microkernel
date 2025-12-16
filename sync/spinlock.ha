use atomic;
use time;

export type spinlock = struct {
	ticket: u64,
	turn: u64,
};

// Initializes a new [[spinlock]].
export def SPINLOCK_INIT = spinlock { ... };

// Forward declaration
fn log::printstr(s: str) void;

// Acquires a [[spinlock]].
export fn acquire(lock: *spinlock) void = {
	const ticket = atomic::addu64(&lock.ticket, 1) - 1;
	const deadline = time::get_ticks() + time::get_rate();
	let deadlock = false;
	for (let i = 0z; lock.turn != ticket; i += 1) {
		if (time::get_ticks() > deadline && !deadlock) {
			log::printstr("Warning: potential deadlock detected");
			deadlock = true;
		};
	};
};

// Releases a [[spinlock]].
export fn release(lock: *spinlock) void = {
	atomic::addu64(&lock.turn, 1);
};
