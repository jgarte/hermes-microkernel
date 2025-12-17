use arch::dev;
use arch::x86_64;

// Disables the timer which preempts userspace.
export fn disable_preempt() void = {
	// TODO: Enable/disable PIT
	dev::apic_disable_timer();
};

// Enables the timer which preempts userspace.
export fn enable_preempt() void = {
	// TODO: Enable/disable PIT
	dev::apic_enable_timer(x86_64::irq::LAPIC_TIMER);
};
