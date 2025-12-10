use arch::x86_64;
use bytes;
use caps;
use errors::{errno, EWRONGTYPE};
use mmu;
use uapi::{ctype};

export type pdpt = struct {
	caps::capability,
	phys: uintptr,
	pml4: uintptr,
	vaddr: uintptr,
};

static assert(size(pdpt) <= size(caps::cslot));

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
		phys = phys,
		pml4 = 0,
		vaddr = 0,
	};
	return cslot;
};
