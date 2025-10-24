use bytes;
use caps;
use caps::{ctype};
use errors::{errno};
use mmu;

export type page = struct {
	caps::capability,
	phys: uintptr,
	pml4: uintptr,
	vaddr: uintptr,
};

static assert(size(page) <= size(caps::cslot));

// Allocates a page capability.
export fn page_init(
	cslot: *caps::cslot,
	mem: *caps::capability,
	device: bool = false,
) (*caps::capability | errno) = {
	const phys = memory_alloc(mem, 1)?;
	if (!device) {
		bytes::zero(mmu::page_bytes(phys));
	};

	let cslot = cslot: *page;
	*cslot = page {
		header = ctype::PAGE,
		phys = phys,
		pml4 = 0,
		vaddr = 0,
	};
	return cslot;
};
