use arch::x86_64;
use bytes;
use caps;
use caps::{ctype};
use errno::{errno, EWRONGTYPE};
use mmu;

export type vspace = struct {
	caps::capability,
	pml4: uintptr,
};

static assert(size(vspace) <= size(caps::cslot));

fn vspace_open(cap: *caps::capability) ((*vspace, *x86_64::pml4) | errno) = {
	if (!caps::istype(cap, ctype::VSPACE)) {
		return EWRONGTYPE;
	};
	const cap = cap: *vspace;
	const table = mmu::phys_tokernel(cap.pml4): *x86_64::pml4;
	return (cap, table);
};

// Allocates a vspace.
export fn vspace_init(
	cslot: *caps::cslot,
	mem: *caps::capability,
) (*caps::capability | errno) = {
	const phys = memory_alloc(mem, 1)?;
	bytes::zero(mmu::page_bytes(phys));

	let cslot = cslot: *vspace;
	*cslot = vspace {
		header = ctype::VSPACE,
		pml4 = phys,
	};
	return cslot;
};
