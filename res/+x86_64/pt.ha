use arch::x86_64;
use bytes;
use caps;
use caps::{ctype};
use errors::{errno, EWRONGTYPE};
use mmu;

export type pt = struct {
	caps::capability,
	phys: uintptr,
	pml4: uintptr,
	vaddr: uintptr,
};

static assert(size(pt) <= size(caps::cslot));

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
		phys = phys,
		pml4 = 0,
		vaddr = 0,
	};
	return cslot;
};
