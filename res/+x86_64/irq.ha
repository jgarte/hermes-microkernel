use arch;
use arch::{machflag};
use arch::dev;
use caps;
use errors::{errno, EWRONGTYPE, ERANGE, EBUSY};
use types;
use uapi;
use uapi::{ctype};

export type irq_kind = enum u8 {
	IRQ,
	IOAPIC,
	MSI,
};

export type irq = struct {
	caps::capability,
	kind: irq_kind,
	vec: u8,
	union {
		irq: u8, // IRQ
		gsi: u8, // IOAPIC
	},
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
	let refs = irq_get_refs(vec);
	if (*refs != 0) {
		return EBUSY;
	};
	*refs = 1;

	*cslot = irq {
		header = ctype::IRQ,
		kind = irq_kind::IRQ,
		irq = irqno,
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
	let _note = irq_get_note(irq.vec);
	if (caps::istype(note, ctype::NULL)) {
		caps::destroy(_note)?;
		irq_mask(irq);
	} else if (caps::istype(note, ctype::NOTIFICATION)) {
		caps::copy(_note, note)?;
		irq_unmask(irq);
	} else {
		return EWRONGTYPE;
	};
};

fn irq_mask(irq: *irq) void = {
	const cpu = arch::getcpu();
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

fn irq_unmask(irq: *irq) void = {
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

// Delivers an IRQ to the registered notification capability, if any.
export fn irq_deliver(vec: u8) bool = {
	const note = irq_get_note(vec);
	if (caps::istype(note, ctype::NULL)) {
		return false;
	};
	notification_signal(note, 1)!;
	return true;
};

// Acknowledges an IRQ.
export fn irq_ack(cap: *caps::capability) (void | errno) = {
	const irq = irq_open(cap)?;
	irq_unmask(irq);

	switch (irq.kind) {
	case irq_kind::IRQ =>
		if (arch::feat & machflag::ACPI != 0) {
			const gsi = dev::irq_to_gsi(irq.irq);
			apic_ack_gsi(irq, gsi);
		} else {
			arch::pic_eoi(irq.irq);
		};
	case irq_kind::IOAPIC =>
		abort(); // TODO
	case irq_kind::MSI =>
		abort(); // TODO
	};
};

fn apic_ack_gsi(irq: *irq, gsi: u32) void = {
	const redir = dev::ioapic_read_redir(gsi);
	const local = arch::getcpu();
	// TODO: ack non-local interrupts
	assert(local.lapic == (redir >> dev::IOAPIC_REDIR_DEST) & 0xFF);

	dev::apic_eoi();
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
	let refs = irq_get_refs(src.vec);
	if (*refs == types::U8_MAX) {
		return ERANGE;
	};
	*refs += 1;
	return caps::copy_generic(dest, src);
};

fn irq_destroy(cap: *caps::capability) (void | errno) = {
	const cap = irq_open(cap)?;
	let note = irq_get_note(cap.vec);
	let refs = irq_get_refs(cap.vec);
	*refs -= 1;
	if (*refs != 0) {
		return;
	};

	irq_mask(cap);
	caps::destroy(note)?;
};
