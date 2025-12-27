use caps;
use errors::{errno, ERANGE, EEXIST};
use uapi;
use uapi::{ctype};

export type irqcontrol = struct {
	caps::capability,
};

static assert(size(irqcontrol) <= size(caps::cslot));

let irq_handlers: [uapi::VECTOR_MAX]caps::cslot = [@undefined...];
let irq_refcounts: [uapi::VECTOR_MAX]u8 = [0...];

// Initializes an IRQ control capability. Note that this is only ever used
// during system initialization, and that the IRQ handlers are global.
export fn irqcontrol_init(
	cslot: *caps::cslot,
) (*caps::capability | errno) = {
	let cslot = cslot: *irqcontrol;
	*cslot = irqcontrol {
		header = ctype::IRQCONTROL,
	};

	for (let irq &.. irq_handlers) {
		irq.header = ctype::NULL;
	};

	return cslot;
};

// Issues an IRQ capability for the given vector.
export fn irqcontrol_issue(
	cap: *caps::capability,
	slot: *caps::cslot,
	irq: u8,
) (*caps::capability | errno) = {
	if (irq < uapi::VECTOR_MIN || irq > uapi::VECTOR_MAX) {
		return ERANGE;
	};
	if (!caps::istype(slot, ctype::NULL)) {
		return EEXIST;
	};
	return irq_init(slot, irq);
};

fn irq_get_note(vec: u8) *caps::cslot = {
	return &irq_handlers[vec];
};

fn irq_get_refs(vec: u8) *u8 = {
	return &irq_refcounts[vec];
};

export const irqcontrol_ctable = caps::ctable {
	copy = &caps::copy_generic,
	move = &caps::move_generic,
	destroy = null,
};
