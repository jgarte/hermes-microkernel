use caps;
use errors::{errno, ENOTSUP, EEXIST, ERANGE};
use res;
use uapi;
use uapi::{ctype};

fn sys_call_mmio(
	mem: *caps::cslot,
	user: u32,
	ap: valist,
) (u64 | errno) = {
	const func = user: uapi::mmio_func;
	switch (func) {
	case uapi::mmio_func::ALLOC =>
		// alloc(caddr, ctype[, size])
		//
		// Errors:
		// - EEXIST: A non-null capability exists at this address
		// - EINVALCADDR: Unable to resolve target cslot
		// - ENOMEM: Insufficient memory available for operation
		const caddr = vaarg(ap, uapi::caddr);
		const cspace = get_cspace();
		let cslot = res::cspace_resolve(cspace, caddr)?;
		if (!caps::istype(cslot, ctype::NULL)) {
			return EEXIST;
		};

		const otype = vaarg(ap, uapi::ctype);
		switch (otype) {
		case ctype::MMIO =>
			const npage = vaarg(ap, size);
			const phys = res::mmio_alloc(mem, npage)?;
			res::mmio_init_from_phys(cslot, phys, npage, true);
		case ctype::PAGE =>
			res::page_init(cslot, mem, true)?;
		case =>
			return ENOTSUP;
		};

		return 0u64;
	case uapi::mmio_func::GET_PHYS =>
		return res::mmio_get_phys(mem)?: u64;
	case =>
		return ENOTSUP;
	};
};
