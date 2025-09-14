use atomic;
use atomic::{memorder};

export type spinlock = struct {
	ticket: u64,
	turn: u64,
};

// Initializes a new [[spinlock]].
export def SPINLOCK_INIT = spinlock { ... };

// Acquires a [[spinlock]].
export fn acquire(lock: *spinlock) void = {
	// TODO: Detect deadlocks?
	const ticket = atomic::addu64(&lock.ticket, 1, memorder::SEQ_CST) - 1;
	for (let i = 0z; lock.turn != ticket; i += 1) {
		void;
	};
};

// Releases a [[spinlock]].
export fn release(lock: *spinlock) void = {
	atomic::addu64(&lock.turn, 1, memorder::SEQ_CST);
};
