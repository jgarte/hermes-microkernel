use errors::{errno, EEXIST, ERANGE};
use hermes;
use test;
use uapi;
use uapi::{ctype};

def PIT_CH0: u16 = 0x40;
def PIT_CMD: u16 = 0x43;
def PIT_SCALE: u64 = 1193180;
def PIT_MASK: u8 = 0xFF;
def PIT_IRQ: u8 = 0;

@test fn irqctl::ISSUE() void = {
	const irqctl = uapi::INIT_CADDR_IRQCONTROL;
	const irq = test::capalloc();

	assert(hermes::irqcontrol_issue_irq(irqctl, irq, uapi::IRQ_MAX + 1)
		as errno == ERANGE);

	hermes::irqcontrol_issue_irq(irqctl, irq, 0)!;
	defer hermes::destroy(irq)!;

	assert(hermes::irqcontrol_issue_irq(irqctl, irq, 0)
		as errno == EEXIST);
};

@test fn irq::pit() void = {
	// On SMP the PIT is used by the kernel for the scheduling interrupt
	if (!smp_available()) {
		test::skip();
	};

	const ioport = test::capalloc();
	hermes::iocontrol_map(uapi::INIT_CADDR_IOCONTROL,
		ioport, PIT_CH0, PIT_CMD)!;
	defer hermes::destroy(ioport)!;

	const irqctl = uapi::INIT_CADDR_IRQCONTROL;
	const irq = test::capalloc();
	hermes::irqcontrol_issue_irq(irqctl, irq, PIT_IRQ)!;
	defer hermes::destroy(irq)!;

	pit_disable(ioport);

	const note = test::memory_alloc(ctype::NOTIFICATION)!;
	defer hermes::destroy(note)!;
	hermes::irq_configure(irq, note)!;

	pit_enable(ioport);

	// Let it tick a few times
	for (let i = 0z; i < 10; i += 1) {
		hermes::wait(note)!;
		hermes::irq_ack(irq)!;
	};
};

// Disables the PIT
fn pit_disable(ioport: uapi::caddr) void = {
	// 0x34: channel 0, lo+hi count, rate generator, binary
	// Will not start counting until [[pit_enable]]
	hermes::ioport_out8(ioport, PIT_CMD, 0x34)!;
};

// Configures the PIT to raise an interrupt every 10ms.
fn pit_enable(ioport: uapi::caddr) void = {
	const divisor = PIT_SCALE / 100;
	hermes::ioport_out8(ioport, PIT_CH0, (divisor & PIT_MASK): u8)!;
	hermes::ioport_out8(ioport, PIT_CH0, ((divisor >> 8) & PIT_MASK): u8)!;
};
