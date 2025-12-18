use arch::x86_64;
use arch::x86_64::{pdpte, pde};
use bytes;
use caps;
use errors::{errno, EWRONGTYPE, ENOENT, EBUSY};
use mmu;
use sync;
use uapi::{ctype};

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

// Unmaps a PD.
export fn pd_unmap(cap: *caps::capability) (void | errno) = {
	const pd = cap: *pd;
	if (pd.pml4 == 0) {
		return ENOENT;
	};

	sync::acquire(&vspace_lock, "pd_unmap: vspace_lock");
	defer sync::release(&vspace_lock);

	// Cannot unmap a PD that is in use
	const table = mmu::phys_tokernel(pd.phys): *x86_64::pd;
	for (let ent .. table) {
		if (ent & pde::P != 0) {
			return EBUSY;
		};
	};

	let ent = mmu::getpdpte(pd.pml4, pd.vaddr) as *pdpte;
	*ent = 0;

	pd.pml4 = 0;
};

export const pd_ctable = caps::ctable {
	move = &caps::move_generic,
	copy = &pd_copy,
	destroy = &pd_destroy,
};

fn pd_copy(dest: *caps::cslot, src: const *caps::capability) (void | errno) = {
	const src = src: *pd;
	memory_ref(src.phys)?;

	// Copies are not mapped
	let dest = dest: *pd;
	*dest = pd {
		header = ctype::PD,
		phys = src.phys,
		...
	};
};

fn pd_destroy(cap: *caps::capability) (void | errno) = {
	const pd = cap: *pd;

	if (pd.pml4 != 0) {
		pd_unmap(cap)?;
	};

	const mem = memory_from_phys(pd.phys);
	const mem = memory_lock(mem);
	defer memory_unlock(mem);

	memory_unref(mem, pd.phys);
};
