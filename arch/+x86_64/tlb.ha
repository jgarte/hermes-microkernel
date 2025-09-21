use mmu;

// Invalidates the TLB for a virtual address on all affected CPUs.
export fn tlb_inval(virt: uintptr) void = {
	mmu::tlb_inval_local(virt);
	// TODO: TLB shootdown
};

// Invalidates the entire TLB for the all affected CPUs.
export fn tlb_flush() void = {
	mmu::tlb_flush_local();
	// TODO: TLB shootdown
};
