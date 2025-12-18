use arch::x86_64;
use arch::x86_64::{pml4e, pdpte};
use bytes;
use caps;
use errors::{errno, EWRONGTYPE, ENOENT, EBUSY};
use mmu;
use sync;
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

// Unmaps a PDPT.
export fn pdpt_unmap(cap: *caps::capability) (void | errno) = {
	const pdpt = cap: *pdpt;
	if (pdpt.pml4 == 0) {
		return ENOENT;
	};

	sync::acquire(&vspace_lock, "pdpt_unmap: vspace_lock");
	defer sync::release(&vspace_lock);

	// Cannot unmap a PDPT that is in use
	const table = mmu::phys_tokernel(pdpt.phys): *x86_64::pdpt;
	for (let ent .. table) {
		if (ent & pdpte::P != 0) {
			return EBUSY;
		};
	};

	let ent = mmu::getpml4e(pdpt.pml4, pdpt.vaddr);
	*ent = 0;

	pdpt.pml4 = 0;
};

export const pdpt_ctable = caps::ctable {
	move = &caps::move_generic,
	copy = &pdpt_copy,
	destroy = &pdpt_destroy,
};

fn pdpt_copy(dest: *caps::cslot, src: const *caps::capability) (void | errno) = {
	const src = src: *pdpt;
	memory_ref(src.phys)?;

	// Copies are not mapped
	let dest = dest: *pdpt;
	*dest = pdpt {
		header = ctype::PDPT,
		phys = src.phys,
		...
	};
};

fn pdpt_destroy(cap: *caps::capability) (void | errno) = {
	const pdpt = cap: *pdpt;

	if (pdpt.pml4 != 0) {
		pdpt_unmap(cap)?;
	};

	const mem = memory_from_phys(pdpt.phys);
	const mem = memory_lock(mem);
	defer memory_unlock(mem);

	memory_unref(mem, pdpt.phys);
};
