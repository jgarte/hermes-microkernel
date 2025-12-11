use caps;
use errors::{errno, ENOTSUP, EEXIST};
use res;
use uapi;
use uapi::{ctype};

fn sys_call_memory(
	mem: *caps::cslot,
	user: u32,
	args: valist,
) (u64 | errno) = {
	const func = user: uapi::memory_func;
	switch (func) {
	case uapi::memory_func::ALLOC =>
		// alloc(caddr, ctype[, size])
		//
		// Returns:
		// - Number of capabilities allocated (1)
		//
		// Errors:
		// - EEXIST: A non-null capability exists at this address
		// - EINVALCADDR: Unable to resolve target cslot
		// - ENOMEM: Insufficient memory available for operation
		const caddr = vaarg(args, uapi::caddr);
		const cspace = get_cspace();
		let cslot = res::cspace_resolve(cspace, caddr)?;
		if (!caps::istype(cslot, ctype::NULL)) {
			return EEXIST;
		};

		const otype = vaarg(args, uapi::ctype);
		switch (otype) {
		case ctype::MEMORY =>
			abort(); // TODO
		case ctype::CSPACE =>
			abort(); // TODO
		case ctype::VSPACE =>
			abort(); // TODO
		case ctype::TASK =>
			abort(); // TODO
		case ctype::PAGE =>
			res::page_init(cslot, mem)?;
			return 1u64;
		case =>
			return arch_memory_alloc(mem, cslot, otype, args);
		};
	case =>
		return ENOTSUP;
	};
};
