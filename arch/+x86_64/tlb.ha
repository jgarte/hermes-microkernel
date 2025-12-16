use arch::dev;
use arch::x86_64;
use mmu;
use sync;

// TODO: make these more specific
// - Only invalidate a given PCID
// - Only shootdown CPUs that also have that table mapped

// Invalidates the TLB for a virtual address on all affected CPUs.
export fn tlb_inval(virt: uintptr) void = {
	mmu::tlb_inval_local(virt);
	// TODO: Send IPIs to affected CPUs
};

// Invalidates the entire TLB for the all affected CPUs.
export fn tlb_flush() void = {
	mmu::tlb_flush_local();
	// TODO: Send IPIs to affected CPUs
};
