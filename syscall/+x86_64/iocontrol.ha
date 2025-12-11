use caps;
use errors::{errno, ENOTSUP};
use res;
use uapi;

fn sys_call_iocontrol(
	ioctl: *caps::cslot,
	user: u32,
	args: valist,
) (u64 | errno) = {
	const func = user: uapi::iocontrol_func;
	switch (func) {
	case uapi::iocontrol_func::MAP =>
		// map(caddr, min, max)
		//
		// Errors:
		// - EEXIST: A non-null capability exists at this address
		// - EBUSY: This port range is already mapped
		const caddr = vaarg(args, uapi::caddr);
		const min = vaarg(args, u16);
		const max = vaarg(args, u16);
		const cspace = get_cspace();
		let cslot = res::cspace_resolve(cspace, caddr)?;
		res::iocontrol_map(ioctl, cslot, min, max)?;
		return 0u64;
	case =>
		return ENOTSUP;
	};
};
