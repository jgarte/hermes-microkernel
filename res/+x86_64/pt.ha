use arch::x86_64;
use arch::x86_64::{pde, pte};
use bytes;
use caps;
use errors::{errno, EWRONGTYPE, ENOENT, EBUSY};
use mmu;
use sync;
use uapi::{ctype};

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

// Unmaps a PT.
export fn pt_unmap(cap: *caps::capability) (void | errno) = {
	const pt = cap: *pt;
	if (pt.pml4 == 0) {
		return ENOENT;
	};

	sync::acquire(&vspace_lock, "pt_unmap: vspace_lock");
	defer sync::release(&vspace_lock);

	// Cannot unmap a PT that is in use
	const table = mmu::phys_tokernel(pt.phys): *x86_64::pt;
	for (let ent .. table) {
		if (ent & pte::P != 0) {
			return EBUSY;
		};
	};

	let ent = mmu::getpde(pt.pml4, pt.vaddr) as *pde;
	*ent = 0;

	pt.pml4 = 0;
};

export const pt_ctable = caps::ctable {
	move = &caps::move_generic,
	copy = &pt_copy,
	destroy = &pt_destroy,
};

fn pt_copy(dest: *caps::cslot, src: const *caps::capability) (void | errno) = {
	const src = src: *pt;
	memory_ref(src.phys)?;

	// Copies are not mapped
	let dest = dest: *pt;
	*dest = pt {
		header = ctype::PT,
		phys = src.phys,
		...
	};
};

fn pt_destroy(cap: *caps::capability) (void | errno) = {
	const pt = cap: *pt;

	if (pt.pml4 != 0) {
		pt_unmap(cap)?;
	};

	const mem = memory_from_phys(pt.phys);
	const mem = memory_lock(mem);
	defer memory_unlock(mem);

	memory_unref(mem, pt.phys);
};
