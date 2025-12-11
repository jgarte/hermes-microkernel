use caps;
use errors::{errno, ENOTSUP};
use res;
use uapi;

fn sys_call_ioport(
	ioport: *caps::cslot,
	user: u32,
	args: valist,
) (u64 | errno) = {
	const func = user: uapi::ioport_func;
	switch (func) {
	case uapi::ioport_func::IN8 =>
		return res::ioport_in8(ioport, vaarg(args, u16))?: u64;
	case uapi::ioport_func::IN16 =>
		return res::ioport_in16(ioport, vaarg(args, u16))?: u64;
	case uapi::ioport_func::IN32 =>
		return res::ioport_in32(ioport, vaarg(args, u16))?: u64;
	case uapi::ioport_func::OUT8 =>
		res::ioport_out8(ioport, vaarg(args, u16), vaarg(args, u8))?;
		return 0u64;
	case uapi::ioport_func::OUT16 =>
		res::ioport_out16(ioport, vaarg(args, u16), vaarg(args, u16))?;
		return 0u64;
	case uapi::ioport_func::OUT32 =>
		res::ioport_out32(ioport, vaarg(args, u16), vaarg(args, u32))?;
		return 0u64;
	case =>
		return ENOTSUP;
	};
};
