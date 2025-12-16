let tsc_rate = 0u64;

// Initializes the TSC rate.
export fn init_tsc(rate: u64) void = {
	tsc_rate = rate;
};

// Reads the current TSC value.
export fn rdtsc() u64;

// Returns the current value of a monotonically increasing timer.
export fn get_ticks() u64 = {
	return rdtsc();
};

// Returns the rate of the [[get_ticks]] timer in Hz.
export fn get_rate() u64 = {
	return tsc_rate;
};
