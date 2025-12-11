use errors::{errno};
use rt;
use uapi;
use uapi::{iocontrol_func};

// Maps an I/O port, creating an I/O port capability.
export fn iocontrol_map(
	ioctl: uapi::caddr,
	ioport: uapi::caddr,
	min: u16,
	max: u16,
) (void | errno) = {
	rt::check_void(rt::sys_call(
		ioctl | iocontrol_func::MAP << 32,
		ioport, min, max))?;
};
