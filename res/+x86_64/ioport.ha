use arch::x86_64;
use caps;
use errors::{errno, EBUSY, ERANGE};
use uapi::{ctype};

export type ioport = struct {
	caps::capability,
	min: u16,
	max: u16,
};

// Initializes an I/O port capability.
export fn ioport_init(
	cslot: *caps::cslot,
	min: u16,
	max: u16,
) *caps::capability = {
	let cslot = cslot: *ioport;
	*cslot = ioport {
		header = ctype::IOPORT,
		min = min,
		max = max,
	};
	return cslot;
};

// Reads an 8-bit value from an I/O port.
export fn ioport_in8(cap: *caps::capability, port: u16) (u8 | errno) = {
	ioport_validate(cap, port)?;
	return x86_64::inb(port);
};

// Reads a 16-bit value from an I/O port.
export fn ioport_in16(cap: *caps::capability, port: u16) (u16 | errno) = {
	ioport_validate(cap, port)?;
	return x86_64::inw(port);
};

// Reads a 32-bit value from an I/O port.
export fn ioport_in32(cap: *caps::capability, port: u16) (u32 | errno) = {
	ioport_validate(cap, port)?;
	return x86_64::inl(port);
};

// Writes an 8-bit value to an I/O port.
export fn ioport_out8(
	cap: *caps::capability,
	port: u16,
	value: u8,
) (void | errno) = {
	ioport_validate(cap, port)?;
	x86_64::outb(port, value);
};

// Writes a 16-bit value to an I/O port.
export fn ioport_out16(
	cap: *caps::capability,
	port: u16,
	value: u16,
) (void | errno) = {
	ioport_validate(cap, port)?;
	x86_64::outw(port, value);
};

// Writes a 32-bit value to an I/O port.
export fn ioport_out32(
	cap: *caps::capability,
	port: u16,
	value: u32,
) (void | errno) = {
	ioport_validate(cap, port)?;
	x86_64::outl(port, value);
};

fn ioport_validate(cap: *caps::capability, port: u16) (void | errno) = {
	const ioport = cap: *ioport;
	const port = port: u32;
	if (port < ioport.min || port > ioport.max) {
		return ERANGE;
	};
};

// I/O port ctable implementation
export const ioport_ctable = caps::ctable {
	copy = &ioport_copy,
	move = &caps::move_generic,
	destroy = &ioport_destroy,
};

fn ioport_copy(dest: *caps::cslot, src: const *caps::capability) (void | errno) = {
	// TODO: Should we implement reference counts for I/O port caps?
	return EBUSY;
};

fn ioport_destroy(cap: *caps::capability) (void | errno) = {
	const ioport = cap: const *ioport;
	iocontrol_unmap(ioport.min, ioport.max);
};
