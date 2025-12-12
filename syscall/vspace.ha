use caps;
use errors::{errno, ENOTSUP};
use res;
use uapi;
use uapi::{map_flag};

fn sys_call_vspace(
	vspace: *caps::cslot,
	user: u32,
	ap: valist,
) (u64 | errno) = {
	const func = user: uapi::vspace_func;
	const cspace = get_cspace();
	switch (func) {
	case uapi::vspace_func::MAP =>
		// map(vaddr: uintptr, object: caddr, flags: map_flag)
		const vaddr = vaarg(ap, uintptr);
		const object = vaarg(ap, uapi::caddr);
		const flags = vaarg(ap, map_flag);
		validate_map_flags(flags)?;
		const object = res::cspace_resolve(cspace, object)?;
		res::vspace_map(vspace, vaddr, object, flags)?;
		return 0u64;
	case uapi::vspace_func::REMAP =>
		// remap(object: caddr, flags: map_flag)
		const object = vaarg(ap, uapi::caddr);
		const flags = vaarg(ap, map_flag);
		validate_map_flags(flags)?;
		const object = res::cspace_resolve(cspace, object)?;
		res::vspace_remap(vspace, object, flags)?;
		return 0u64;
	case =>
		return ENOTSUP;
	};
};

fn validate_map_flags(flag: map_flag) (void | errno) = {
	if (flag & ~map_flag::VALID_FLAGS != 0) {
		return ENOTSUP;
	};
};
