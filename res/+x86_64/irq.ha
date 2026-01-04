use arch;
use arch::{machflag};
use arch::dev;
use caps;
use errors::{errno, EWRONGTYPE, ERANGE, EBUSY, EINVALID};
use types;
use uapi;
use uapi::{ctype};

export type irq = struct {
	caps::capability,
	vec: u8,
};

static assert(size(irq) <= size(caps::cslot));

// Initializes an IRQ capability for a legacy IRQ.
//
// Legacy IRQs are mapped to fixed vectors from 32-48, such that IRQ 0 is
// assigned to interrupt vector 32. In APIC mode, an appropriate I/O APIC
// redirect is configured, with any applicable I/O source overrides taken into
// account. Without APIC, the appropriate PIC vector is unmasked.
export fn irq_init_irq(
	cslot: *caps::cslot,
	irqno: u8,
) (*caps::capability | errno) = {
	let cslot = cslot: *irq;

	const vec = irqno + arch::PIC1_OFFS;
	let handler = irq_get_handler(vec);
	if (handler.refs != 0) {
		return EBUSY;
	};
	handler.refs = 1;
	handler.kind = irq_kind::IRQ;
	handler.irq = irqno;

	*cslot = irq {
		header = ctype::IRQ,
		vec = vec,
	};
	return cslot;
};

// Configures an IRQ capability to signal a notification, or removes the
// notification associated with an IRQ capability.
export fn irq_configure(
	cap: *caps::capability,
	note: *caps::capability,
) (void | errno) = {
	const irq = irq_open(cap)?;
	const handler = irq_get_handler(irq.vec);
	if (caps::istype(note, ctype::NULL)) {
		caps::destroy(&handler.note)?;
		irq_mask(handler);
	} else if (caps::istype(note, ctype::NOTIFICATION)) {
		caps::copy(&handler.note, note)?;
		irq_unmask(handler);
	} else {
		return EWRONGTYPE;
	};
};

// Acknowledges an IRQ.
export fn irq_ack(cap: *caps::capability) (void | errno) = {
	// Internally we always ack interrupts as soon as they come in on the
	// CPU that receives them, then mask it until userspace calls this
	// function. This ensures that the interrupt is ack'ed correctly
	// regardless of which CPU is running the driver responsible for
	// processing it. irq_unmask always installs an I/O APIC redirect on the
	// local CPU so this will migrate the IRQ handler over to the CPU
	// running the driver, so that in case the scheduler moves the process
	// the IRQ redirect will shortly follow.
	const irq = irq_open(cap)?;
	const irq = irq_get_handler(irq.vec);
	if (!caps::istype(&irq.note, ctype::NOTIFICATION)) {
		return EINVALID;
	};
	irq_unmask(irq);
};

// Delivers an IRQ to the registered notification capability, if any.
export fn irq_deliver(vec: u8) bool = {
	const irq = irq_get_handler(vec);
	if (caps::istype(&irq.note, ctype::NULL)) {
		return false;
	};

	notification_signal(&irq.note, 1)!;

	switch (irq.kind) {
	case irq_kind::IRQ =>
		if (arch::feat & machflag::ACPI != 0) {
			dev::apic_eoi();
		} else {
			arch::pic_eoi(irq.irq);
		};
	case irq_kind::IOAPIC =>
		abort(); // TODO
	case irq_kind::MSI =>
		abort(); // TODO
	};

	irq_mask(irq);
	return true;
};

fn irq_mask(irq: *irq_handler) void = {
	switch (irq.kind) {
	case irq_kind::IRQ =>
		if (arch::feat & machflag::ACPI != 0) {
			const gsi = dev::irq_to_gsi(irq.irq);
			dev::ioapic_write_redir(gsi, 1 << dev::IOAPIC_REDIR_MASK);
		} else {
			arch::pic_mask(irq.irq);
		};
	case irq_kind::IOAPIC =>
		abort(); // TODO
	case irq_kind::MSI =>
		abort(); // TODO
	};
};

fn irq_unmask(irq: *irq_handler) void = {
	const cpu = arch::getcpu();
	switch (irq.kind) {
	case irq_kind::IRQ =>
		if (arch::feat & machflag::ACPI != 0) {
			const gsi = dev::irq_to_gsi(irq.irq);
			const redir = irq.vec |
				(cpu.lapic << dev::IOAPIC_REDIR_DEST);
			dev::ioapic_write_redir(gsi, redir);
		} else {
			arch::pic_unmask(irq.irq);
		};
	case irq_kind::IOAPIC =>
		abort(); // TODO
	case irq_kind::MSI =>
		abort(); // TODO
	};
};

fn irq_open(cap: *caps::capability) (*irq | errno) = {
	if (!caps::istype(cap, ctype::IRQ)) {
		return EWRONGTYPE;
	};
	return cap: *irq;
};

export const irq_ctable = caps::ctable {
	copy = &irq_copy,
	move = &caps::move_generic,
	destroy = &irq_destroy,
};

fn irq_copy(dest: *caps::cslot, src: const *caps::capability) (void | errno) = {
	const src = irq_open(src)?;
	let irq = irq_get_handler(src.vec);
	if (irq.refs == types::U8_MAX) {
		return ERANGE;
	};
	irq.refs += 1;
	return caps::copy_generic(dest, src);
};

fn irq_destroy(cap: *caps::capability) (void | errno) = {
	const cap = irq_open(cap)?;
	let irq = irq_get_handler(cap.vec);
	irq.refs -= 1;
	if (irq.refs != 0) {
		return;
	};

	irq_mask(irq);
	caps::destroy(&irq.note)?;
};
