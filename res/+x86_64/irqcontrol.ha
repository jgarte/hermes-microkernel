use caps;
use errors::{errno, ERANGE, EEXIST};
use uapi;
use uapi::{ctype};

export type irqcontrol = struct {
	caps::capability,
};

static assert(size(irqcontrol) <= size(caps::cslot));

export type irq_kind = enum u8 {
	IRQ,
	IOAPIC,
	MSI,
};

export type irq_handler = struct {
	note: caps::cslot,
	kind: irq_kind,
	vec: u8,
	refs: u8,
	union {
		irq: u8, // IRQ
		gsi: u8, // IOAPIC
	},
};

let irq_handlers: [uapi::VECTOR_MAX]irq_handler = [@undefined...];

// Initializes an IRQ control capability. Note that this is only ever used
// during system initialization, and that the IRQ handlers are global.
export fn irqcontrol_init(
	cslot: *caps::cslot,
) (*caps::capability | errno) = {
	let cslot = cslot: *irqcontrol;
	*cslot = irqcontrol {
		header = ctype::IRQCONTROL,
	};

	for (let vec = 0u8; vec < uapi::VECTOR_MAX; vec += 1) {
		let irq = &irq_handlers[vec];
		irq.note.header = ctype::NULL;
		irq.vec = vec;
	};

	return cslot;
};

// Issues an IRQ capability for the given legacy IRQ.
export fn irqcontrol_issue_irq(
	cap: *caps::capability,
	slot: *caps::cslot,
	irq: u8,
) (*caps::capability | errno) = {
	if (irq > 16) {
		return ERANGE;
	};
	if (!caps::istype(slot, ctype::NULL)) {
		return EEXIST;
	};
	return irq_init_irq(slot, irq);
};

fn irq_get_handler(vec: u8) *irq_handler = {
	return &irq_handlers[vec];
};

export const irqcontrol_ctable = caps::ctable {
	copy = &caps::copy_generic,
	move = &caps::move_generic,
	destroy = null,
};
