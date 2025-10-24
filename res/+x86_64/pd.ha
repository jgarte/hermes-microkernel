use arch::x86_64;
use bytes;
use caps;
use caps::{ctype};
use errors::{errno, EWRONGTYPE};
use mmu;

export type pd = struct {
	caps::capability,
	phys: uintptr,
	pml4: uintptr,
	vaddr: uintptr,
};

static assert(size(pd) <= size(caps::cslot));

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
		phys = phys,
		pml4 = 0,
		vaddr = 0,
	};
	return cslot;
};
