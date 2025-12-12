use caps;
use errors::{errno, ENOTSUP, EEXIST};
use res;
use uapi;
use uapi::{ctype};
use log;

fn sys_call_cspace(
	cspace: *caps::cslot,
	user: u32,
	ap: valist,
) (u64 | errno) = {
	const func = user: uapi::cspace_func;
	switch (func) {
	case uapi::cspace_func::SET_GUARD =>
		// set_guard(guard: u32, bits: u8)
		const guard = vaarg(ap, uint);
		const bits = vaarg(ap, u8);
		res::cspace_set_guard(cspace, guard, bits)?;
		return 0u64;
	case uapi::cspace_func::COPY =>
		// copy(dest: caddr, src: caddr)
		//
		// Capability addresses are relative to the invoked CSpace.
		const dest_addr = vaarg(ap, uapi::caddr);
		const src_addr = vaarg(ap, uapi::caddr);

		const dest_slot = res::cspace_resolve(cspace, dest_addr)?;
		const src_slot = res::cspace_resolve(cspace, src_addr)?;
		if (!caps::istype(dest_slot, ctype::NULL)) {
			return EEXIST;
		};

		caps::copy(dest_slot, src_slot)?;
		return 0u64;
	case uapi::cspace_func::MOVE =>
		// move(dest: caddr, src: caddr)
		//
		// Capability addresses are relative to the invoked CSpace.
		const dest_addr = vaarg(ap, uapi::caddr);
		const src_addr = vaarg(ap, uapi::caddr);

		const dest_slot = res::cspace_resolve(cspace, dest_addr)?;
		const src_slot = res::cspace_resolve(cspace, src_addr)?;
		if (!caps::istype(dest_slot, ctype::NULL)) {
			return EEXIST;
		};

		caps::move(dest_slot, src_slot)?;
		return 0u64;
	case uapi::cspace_func::DESTROY =>
		// destroy(addr: caddr)
		//
		// Capability addresses are relative to the invoked CSpace.
		const addr = vaarg(ap, uapi::caddr);
		const slot = res::cspace_resolve(cspace, addr)?;
		caps::destroy(slot)?;
		return 0u64;
	case =>
		return ENOTSUP;
	};
};
