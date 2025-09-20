use arch::x86_64;
use bytes;
use caps;
use caps::{ctype};
use errno::{errno, EWRONGTYPE};
use mmu;

export type pd = struct {
	caps::capability,
	pd: uintptr,
	pml4: uintptr,
	vaddr: uintptr,
};

static assert(size(pd) <= size(caps::cslot));

fn pd_open(cap: *caps::capability) ((*pd, *x86_64::pd) | errno) = {
	if (!caps::istype(cap, ctype::PD)) {
		return EWRONGTYPE;
	};
	const cap = cap: *pd;
	const table = mmu::phys_tokernel(cap.pd): *x86_64::pd;
	return (cap, table);
};

// Allocates a PD (page directory).
export fn pd_init(
	cslot: *caps::cslot,
	mem: *caps::capability,
) (*caps::capability | errno) = {
	const phys = memory_alloc(mem, 1)?;
	bytes::zero(mmu::page_bytes(phys));

	let cslot = cslot: *pd;
	*cslot = pd {
		header = ctype::PD,
		pd = phys,
		pml4 = 0,
		vaddr = 0,
	};
	return cslot;
};
