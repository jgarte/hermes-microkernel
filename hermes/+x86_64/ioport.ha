use errors::{errno};
use rt;
use uapi;
use uapi::{ioport_func};

// Reads an 8-bit value from an I/O port.
export fn ioport_in8(
	ioport: uapi::caddr,
	port: u16,
) (u8 | errno) = {
	return rt::check_u64(rt::sys_call(
		ioport | ioport_func::IN8 << 32, port))?: u8;
};

// Reads a 16-bit value from an I/O port.
export fn ioport_in16(
	ioport: uapi::caddr,
	port: u16,
) (u16 | errno) = {
	return rt::check_u64(rt::sys_call(
		ioport | ioport_func::IN16 << 32, port))?: u16;
};

// Reads a 32-bit value from an I/O port.
export fn ioport_in32(
	ioport: uapi::caddr,
	port: u16,
) (u32 | errno) = {
	return rt::check_u64(rt::sys_call(
		ioport | ioport_func::IN32 << 32, port))?: u32;
};

// Writes an 8-bit value to an I/O port.
export fn ioport_out8(
	ioport: uapi::caddr,
	port: u16,
	value: u8,
) (void | errno) = {
	rt::check_void(rt::sys_call(
		ioport | ioport_func::OUT8 << 32,
		port, value))?;
};

// Writes a 16-bit value to an I/O port.
export fn ioport_out16(
	ioport: uapi::caddr,
	port: u16,
	value: u16,
) (void | errno) = {
	rt::check_void(rt::sys_call(
		ioport | ioport_func::OUT16 << 32,
		port, value))?;
};

// Writes a 32-bit value to an I/O port.
export fn ioport_out32(
	ioport: uapi::caddr,
	port: u16,
	value: u32,
) (void | errno) = {
	rt::check_void(rt::sys_call(
		ioport | ioport_func::OUT32 << 32,
		port, value))?;
};
