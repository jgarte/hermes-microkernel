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

	const self = getcpu();
	for (let cpu &.. cpus) {
		if (cpu == self) {
			continue;
		};
		sync::acquire(&cpu.ipi.lock);
		defer sync::release(&cpu.ipi.lock);
		cpu.ipi.kind = ipi::TLB_FLUSH_ADDR;
		cpu.ipi.virt = virt;
		dev::lapic_send_ipi(cpu.lapic, x86_64::irq::IPI);
	};
};

// Invalidates the entire TLB for the all affected CPUs.
export fn tlb_flush() void = {
	mmu::tlb_flush_local();

	const self = getcpu();
	for (let cpu &.. cpus) {
		if (cpu == self) {
			continue;
		};
		sync::acquire(&cpu.ipi.lock);
		defer sync::release(&cpu.ipi.lock);
		cpu.ipi.kind = ipi::TLB_FLUSH;
		dev::lapic_send_ipi(cpu.lapic, x86_64::irq::IPI);
	};
};
