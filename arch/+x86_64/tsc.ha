use time;

type tsc_interval = struct {
	start: u64,
	stop: u64,
};

// tsc.s
fn measuretsc(out: *tsc_interval) void;

// Measures the TSC clock speed.
export fn init_tsc() void = {
	let timings = tsc_interval { ... };
	measuretsc(&timings);
	time::init_tsc((timings.stop - timings.start) * 100);
};
