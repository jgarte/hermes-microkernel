use arch::x86_64;
use bytes;
use caps;
use caps::{ctype};
use errno::{errno, EWRONGTYPE};
use mmu;

export type pdpt = struct {
	caps::capability,
	pdpt: uintptr,
	pml4: uintptr,
	vaddr: uintptr,
};

static assert(size(pdpt) <= size(caps::cslot));

fn pdpt_open(cap: *caps::capability) ((*pdpt, *x86_64::pdpt) | errno) = {
	if (!caps::istype(cap, ctype::PDPT)) {
		return EWRONGTYPE;
	};
	const cap = cap: *pdpt;
	const table = mmu::phys_tokernel(cap.pdpt): *x86_64::pdpt;
	return (cap, table);
};

// Allocates a PDPT (page directory pointer table).
export fn pdpt_init(
	cslot: *caps::cslot,
	mem: *caps::capability,
) (*caps::capability | errno) = {
	const phys = memory_alloc(mem, 1)?;
	bytes::zero(mmu::page_bytes(phys));

	let cslot = cslot: *pdpt;
	*cslot = pdpt {
		header = ctype::PDPT,
		pdpt = phys,
		pml4 = 0,
		vaddr = 0,
	};
	return cslot;
};
