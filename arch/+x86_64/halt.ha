use arch::x86_64;

// Halts the local CPU permanently.
export fn halt() never = x86_64::halt();

// A [[context]] which idles the local CPU until an interrupt arrives.
export let idle_context: context = @undefined;

@init fn init() void = {
	idle_context = context {
		rip = &x86_64::pause: uintptr: u64,
		cs = SEG_KCODE << 3,
		ss = SEG_KDATA << 3,
		rflags = (1 << 21) | (1 << 9),
		...
	};
};
