use arch::x86_64;
use bytes;
use caps;
use caps::{ctype};
use errno::{errno, EWRONGTYPE};
use mmu;

export type pt = struct {
	caps::capability,
	pt: uintptr,
	pml4: uintptr,
	vaddr: uintptr,
};

static assert(size(pt) <= size(caps::cslot));

fn pt_open(cap: *caps::capability) ((*pt, *x86_64::pt) | errno) = {
	if (!caps::istype(cap, ctype::PT)) {
		return EWRONGTYPE;
	};
	const cap = cap: *pt;
	const table = mmu::phys_tokernel(cap.pt): *x86_64::pt;
	return (cap, table);
};

// Allocates a PT (page table).
export fn pt_init(
	cslot: *caps::cslot,
	mem: *caps::capability,
) (*caps::capability | errno) = {
	const phys = memory_alloc(mem, 1)?;
	bytes::zero(mmu::page_bytes(phys));

	let cslot = cslot: *pt;
	*cslot = pt {
		header = ctype::PT,
		pt = phys,
		pml4 = 0,
		vaddr = 0,
	};
	return cslot;
};
