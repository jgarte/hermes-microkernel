// Based on linux's rwlock_t design
// Fair lock which does not suffer from writer starvation
use atomic;
use debug;
use time;

def WAITING: u64 = 0x100;	// Writer waiting
def LOCKED: u64  = 0x0ff;	// Writer holds the lock
def WMASK: u64   = 0x1ff;	// Writer mask
def SHIFT: u64   = 9;		// Reader count shift
def BIAS: u64    = 1 << SHIFT;

export type rwlock = struct {
	wait_lock: spinlock,
	counts: u64,
	held: u64,
};

export def RWLOCK_INIT = rwlock {
	wait_lock = SPINLOCK_INIT,
	...
};

// Acquires a read lock on an [[rwlock]].
export fn acquire_rd(lock: *rwlock, frames: uint = 1) void = {
	let fp = debug::walk();
	for (let frames = frames; frames > 0; frames -= 1) {
		fp = debug::next(fp) as debug::stackframe;
	};
	const caller = debug::frame_pc(fp);

	const counts = atomic::addu64(&lock.counts, BIAS);
	if (counts & WMASK == 0) {
		atomic::storeu64(&lock.held, caller);
		return;
	};

	atomic::subu64(&lock.counts, BIAS);
	acquire(&lock.wait_lock, frames + 1);
	defer release(&lock.wait_lock);
	atomic::addu64(&lock.counts, BIAS);

	let deadlock = false;
	const held = atomic::loadu64(&lock.held);
	const deadline = time::get_ticks() + time::get_rate();
	for (atomic::loadu64(&lock.counts) & LOCKED != 0) {
		time::spin(5 * time::MILLISECOND);
		if (time::get_ticks() > deadline && !deadlock) {
			log::print_debug("Warning: acquire_rd: potential deadlock detected on",
				lock: uintptr: u64, "held by",
				held, "is wanted by", caller);
			deadlock = true;
		};
	};

	atomic::storeu64(&lock.held, caller);
};

// Releases a read lock on an [[rwlock]].
export fn release_rd(lock: *rwlock) void = {
	atomic::subu64(&lock.counts, BIAS);
};

// Acquires a write lock on an [[rwlock]].
export fn acquire_wr(lock: *rwlock, frames: uint = 1) void = {
	let fp = debug::walk();
	for (let frames = frames; frames > 0; frames -= 1) {
		fp = debug::next(fp) as debug::stackframe;
	};
	const caller = debug::frame_pc(fp);

	let counts = 0u64;
	if (atomic::casu64(&lock.counts, counts, LOCKED)) {
		atomic::storeu64(&lock.held, caller);
		return;
	};

	acquire(&lock.wait_lock, frames + 1);
	defer release(&lock.wait_lock);

	counts = atomic::loadu64(&lock.counts);
	if (counts == 0 && atomic::casu64(&lock.counts, counts, LOCKED)) {
		atomic::storeu64(&lock.held, caller);
		return;
	};

	// Notify readers of waiting writer
	atomic::oru64(&lock.counts, WAITING);

	// Wait for readers to drain out
	let deadlock = false;
	const held = atomic::loadu64(&lock.held);
	const deadline = time::get_ticks() + time::get_rate();
	for (!atomic::casu64(&lock.counts, WAITING, LOCKED)) {
		time::spin(5 * time::MILLISECOND);
		if (time::get_ticks() > deadline && !deadlock) {
			log::print_debug("Warning: acquire_wr: potential deadlock detected on",
				lock: uintptr: u64, "held by",
				held, "is wanted by", caller);
			deadlock = true;
		};
	};

	atomic::storeu64(&lock.held, caller);
};

// Releases a write lock on an [[rwlock]].
export fn release_wr(lock: *rwlock) void = {
	atomic::andu64(&lock.counts, ~LOCKED);
	atomic::storeu64(&lock.held, 0);
};
