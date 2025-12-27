use arch;
use arch::{machflag};
use arch::dev;
use caps;
use errors::{errno, EWRONGTYPE, ERANGE, EBUSY};
use types;
use uapi::{ctype};

export type irq = struct {
	caps::capability,
	vec: u8,
};

static assert(size(irq) <= size(caps::cslot));

// Initializes an IRQ capability.
export fn irq_init(
	cslot: *caps::cslot,
	vec: u8,
) (*caps::capability | errno) = {
	let cslot = cslot: *irq;
	assert(vec != 0, "Invalid IRQ vector");

	let refs = irq_get_refs(vec);
	if (*refs != 0) {
		return EBUSY;
	};
	*refs = 1;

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
	let _note = irq_get_note(irq.vec);
	if (caps::istype(note, ctype::NULL)) {
		caps::destroy(_note)?;
		return;
	} else if (!caps::istype(note, ctype::NOTIFICATION)) {
		return EWRONGTYPE;
	};
	caps::copy(_note, note)?;
};

// Delivers an IRQ to the registered notification capability, if any.
export fn irq_deliver(vec: u8) bool = {
	const note = irq_get_note(vec);
	if (caps::istype(note, ctype::NULL)) {
		return false;
	};
	notification_signal(note, vec)!;
	return true;
};

// Acknowledges an IRQ.
export fn irq_ack(cap: *caps::capability) (void | errno) = {
	const irq = irq_open(cap)?;
	if (arch::feat & machflag::ACPI != 0) {
		dev::apic_eoi();
	} else {
		arch::pic_eoi(irq.vec);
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
	if (*refs == 0) {
		caps::destroy(note)?;
	};
};
