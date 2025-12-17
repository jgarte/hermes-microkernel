use arch::dev;
use arch::x86_64;

// Disables the timer which preempts userspace.
export fn disable_preempt() void = {
	if (feat & machflag::ACPI != 0) {
		dev::apic_disable_timer();
	} else {
		pic_mask(dev::PIT_IRQ);
	};
};

// Enables the timer which preempts userspace.
export fn enable_preempt() void = {
	if (feat & machflag::ACPI != 0) {
		dev::apic_enable_timer(x86_64::irq::LAPIC_TIMER);
	} else {
		pic_unmask(dev::PIT_IRQ);
	};
};
