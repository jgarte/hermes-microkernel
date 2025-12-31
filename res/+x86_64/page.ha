use arch;
use arch::x86_64::{pte};
use bytes;
use caps;
use errors::{errno, ENOENT, ENOTSUP};
use mmu;
use sync;
use uapi::{ctype};

export type page = struct {
	caps::capability,
	mmio: bool,
	phys: uintptr,
	pml4: uintptr,
	vaddr: uintptr,
};

static assert(size(page) <= size(caps::cslot));

// Allocates a page capability.
export fn page_init(
	cslot: *caps::cslot,
	mem: *caps::capability,
	mmio: bool = false,
) (*caps::capability | errno) = {
	const phys = if (mmio) {
		yield mmio_alloc(mem, 1)?;
	} else {
		const phys = memory_alloc(mem, 1)?;
		bytes::zero(mmu::page_bytes(phys));
		yield phys;
	};

	let cslot = cslot: *page;
	*cslot = page {
		header = ctype::PAGE,
		mmio = mmio,
		phys = phys,
		pml4 = 0,
		vaddr = 0,
	};
	return cslot;
};

// Unmaps a mapped page capability.
export fn page_unmap(cap: *caps::capability) (void | errno) = {
	const page = cap: *page;
	if (page.pml4 == 0) {
		return ENOENT;
	};

	sync::acquire(&vspace_lock);
	defer sync::release(&vspace_lock);

	let ent = mmu::getpte(page.pml4, page.vaddr) as *pte;
	*ent = 0;

	page.pml4 = 0;

	arch::tlb_inval(page.vaddr);
};

// Returns the physical address of this page.
export fn page_get_phys(cap: *caps::capability) uintptr = {
	const page = cap: *page;
	return page.phys;
};

export const page_ctable = caps::ctable {
	copy = &page_copy,
	move = &caps::move_generic,
	destroy = &page_destroy,
};

fn page_copy(dest: *caps::cslot, src: const *caps::capability) (void | errno) = {
	const src = src: *page;
	if (src.mmio) {
		// TODO: Is this possible?
		return ENOTSUP;
	};

	memory_ref(src.phys)?;

	// Copies are not mapped
	let dest = dest: *page;
	*dest = page {
		header = ctype::PAGE,
		phys = src.phys,
		...
	};
};

fn page_destroy(cap: *caps::capability) (void | errno) = {
	const page = cap: *page;

	if (page.pml4 != 0) {
		page_unmap(cap)!;
	};

	if (page.mmio) {
		const mmio = mmio_from_phys(page.phys);
		mmio_free(mmio, page.phys, 1);
	} else {
		const mem = memory_from_phys(page.phys);
		const mem = memory_lock(mem);
		defer memory_unlock(mem);

		memory_unref(mem, page.phys);
	};
};
