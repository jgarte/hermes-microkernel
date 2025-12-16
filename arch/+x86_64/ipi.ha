use atomic;
use arch::dev;
use arch::x86_64;
use log;
use mmu;
use sync;

// Forward declaration
fn sched::schedule() void;

// Flags for pending IPIs.
export type ipi = enum u32 {
	NONE,
	TLB_FLUSH,
	TLB_FLUSH_ADDR,
	SCHEDULE,
};

// IPI message.
// TODO: Adapt me into a queue
export type ipi_message = struct {
	lock: sync::spinlock,
	kind: ipi,
	union {
		virt: uintptr,
	},
};

fn handle_ipi(ctx: *context) void = {
	let self = getcpu();
	dev::apic_eoi();
	defer self.ipi.kind = ipi::NONE;

	switch (self.ipi.kind) {
	case ipi::NONE =>
		log::printfln("Warning! CPU {} got an invalid IPI", self.id);
	case ipi::TLB_FLUSH =>
		mmu::tlb_flush_local();
	case ipi::TLB_FLUSH_ADDR =>
		mmu::tlb_inval_local(self.ipi.virt);
	case ipi::SCHEDULE =>
		sched::schedule();
	};
};

// Sends an IPI instructing a remote CPU to reschedule.
export fn ipi_schedule(cpu: *cpu) void = {
	sync::acquire(&cpu.ipi.lock);
	defer sync::release(&cpu.ipi.lock);
	cpu.ipi.kind = ipi::SCHEDULE;
	dev::lapic_send_ipi(cpu.lapic, x86_64::irq::IPI);
};
