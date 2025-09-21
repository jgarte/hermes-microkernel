use arch::x86_64;
use atomic;

// Invalidates the TLB for a virtual address on the local CPU.
//
// See [[arch::tlb_inval]] for TLB shootdowns.
export fn tlb_inval_local(virt: uintptr) void = {
	x86_64::invlpg(virt);
	atomic::membar(atomic::memorder::SEQ_CST);
};

// Invalidates the entire TLB for the local CPU.
//
// See [[arch::tlb_flush]] for TLB shootdowns.
export fn tlb_flush_local() void = {
	const cr3 = x86_64::rdcr3();
	x86_64::wrcr3(cr3);
	atomic::membar(atomic::memorder::SEQ_CST);
};
