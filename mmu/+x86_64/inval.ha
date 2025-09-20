use arch::x86_64;

// Invalidates the TLB for a virtual address.
export fn invalidate(virt: uintptr) void = {
	// TODO: Notify other cores (XXX SMP)
	x86_64::invlpg(virt);
};

// Invalidates the entire TLB.
export fn flush() void = {
	// TODO: Notify other cores (XXX SMP)
	const cr3 = x86_64::rdcr3();
	x86_64::wrcr3(cr3);
};
