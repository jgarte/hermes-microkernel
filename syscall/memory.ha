use caps;
use errors::{errno, ENOTSUP, EEXIST, ERANGE};
use res;
use types;
use uapi;
use uapi::{ctype};

fn sys_call_memory(
	mem: *caps::cslot,
	user: u32,
	ap: valist,
) (u64 | errno) = {
	const func = user: uapi::memory_func;
	switch (func) {
	case uapi::memory_func::ALLOC =>
		// alloc(caddr, ctype[, size])
		//
		// Returns:
		// - Number of free pages remaining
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
		case ctype::MEMORY =>
			const osize = vaarg(ap, size);
			if (osize >= types::UINT_MAX) {
				return ERANGE;
			};
			res::memory_init(cslot, mem, osize: uint)?;
		case ctype::CSPACE =>
			const radix = vaarg(ap, u64);
			if (radix >= types::U8_MAX) {
				return ERANGE;
			};
			res::cspace_init(cslot, mem, radix: u8)?;
		case ctype::VSPACE =>
			res::vspace_init(cslot, mem)?;
		case ctype::TASK =>
			res::task_init(cslot, mem)?;
		case ctype::PAGE =>
			res::page_init(cslot, mem)?;
		case ctype::NOTIFICATION =>
			res::notification_init(cslot, mem)?;
		case ctype::ENDPOINT =>
			res::endpoint_init(cslot, mem)?;
		case =>
			arch_memory_alloc(mem, cslot, otype, ap)?;
		};

		return res::memory_get_free_pages(mem)?: u64;
	case uapi::memory_func::GET_PHYS =>
		return res::memory_get_phys(mem)?: u64;
	case uapi::memory_func::GET_FREE_PAGES =>
		return res::memory_get_free_pages(mem)?: u64;
	case =>
		return ENOTSUP;
	};
};
