// Returns the current time from an arbitrary, monotonic epoch.
export fn now() instant = {
	const rate = get_rate();
	const ticks_per_nano = get_rate() / 100000000;
	const now = get_ticks();
	return instant {
		sec = (now / rate): i64,
		nsec = (now % rate / ticks_per_nano): i64,
	};
};

// Spins for the requested duration.
export fn spin(d: duration) void = {
	const deadline = add(now(), d);
	for (compare(now(), deadline) < 0) {
		void;
	};
};
