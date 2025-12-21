use atomic;
use arch::dev;
use arch::x86_64;
use log;
use mmu;
use sync;
use time;

// Forward declaration
fn sched::schedule() never;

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
	kind: ipi,
	union {
		virt: uintptr,
	},
};

fn handle_ipi(ctx: *context) void = {
	let self = getcpu();
	defer dev::apic_eoi();
	defer atomic::storeu32(&self.ipi.kind: *u32, ipi::NONE);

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
export fn ipi_schedule(cpu: *cpu, wait: bool = false) void = {
	// Don't send IPIs if the remote end cannot be interrupted. This should
	// only occur during startup.
	if (atomic::loadu8(&cpu.interruptable) == 0) {
		return;
	};

	const deadline = time::get_ticks() + time::get_rate() * 2;
	for (!atomic::casu32(&cpu.ipi.kind: *u32, ipi::NONE, ipi::SCHEDULE)) {
		if (time::get_ticks() > deadline) {
			log::println("Warning: IPI dropped (timeout)");
			return;
		};
	};

	dev::lapic_send_ipi(cpu.lapic, x86_64::irq::IPI);

	if (!wait) {
		return;
	};

	for (atomic::loadu32(&cpu.ipi.kind: *u32) != ipi::NONE) {
		if (time::get_ticks() > deadline) {
			log::println("Warning: IPI not acknowledged (timeout)");
			return;
		};
	};
};

// Sends an IPI instructing a remote CPU to wake from idle.
export fn ipi_wake(cpu: *cpu, wait: bool = false) void = {
	if (atomic::loadu8(&cpu.interruptable) == 0) {
		return;
	};

	if (!atomic::casu8(&cpu.idle, 0, 1)) {
		return;
	};

	return ipi_schedule(cpu, wait);
};
