use arch;
use arch::x86_64;
use arch::x86_64::{pml4e, pdpte, pde, pte};
use bytes;
use caps;
use errors::{
	errno,
	EBUSY,
	EEXIST,
	EINVALID,
	ERANGE,
	EWRONGTYPE,
	EFAULT,
	EL1PT,
	EL2PT,
	EL3PT,
};
use mmu;
use mmu::{PAGESIZE};
use sync;
use uapi::{ctype, map_flag};

// XXX: Would be nice to not have a global vspace lock
//
// This lock must be held when mutating page tables
let vspace_lock = sync::SPINLOCK_INIT;

export type vspace = struct {
	caps::capability,
	pml4: uintptr,
};

static assert(size(vspace) <= size(caps::cslot));

// Allocates a vspace.
export fn vspace_init(
	cslot: *caps::cslot,
	mem: *caps::capability,
) (*caps::capability | errno) = {
	const phys = memory_alloc(mem, 1)?;
	bytes::zero(mmu::page_bytes(phys));

	const pml4 = mmu::phys_tokernel(phys): *x86_64::pml4;
	mmu::map_kernel(pml4);

	let cslot = cslot: *vspace;
	*cslot = vspace {
		header = ctype::VSPACE,
		pml4 = phys,
	};
	return cslot;
};

// Maps a page or page table into this address space.
//
// Returns e.g. EL1PT if the intermediate page tables are missing, EEXIST if
// this virtual address is already mapped at the appropriate page table level,
// and EBUSY if the page (or page table) object is already mapped in this or
// another vspace.
export fn vspace_map(
	cap: *caps::capability,
	vaddr: uintptr,
	object: *caps::capability,
	flags: map_flag,
) (void | errno) = {
	const vspace = vspace_open(cap)?;

	const ct = caps::get_type(object);
	if (vaddr >= mmu::IDENT_START) {
		return ERANGE;
	};
	if (vaddr % mmu::UPAGESIZE != 0) {
		return EINVALID;
	};
	switch (ct) {
	case ctype::PAGE, ctype::PT, ctype::PD, ctype::PDPT =>
		void;
	case =>
		return EINVALID;
	};

	sync::acquire(&vspace_lock, "vspace_map: vspace_lock");
	defer sync::release(&vspace_lock);

	const pml4i = vaddr >> 39;
	const pdpti = vaddr >> 30 & 0x1FF;
	const pdi = vaddr >> 21 & 0x1FF;
	const pti = vaddr >> 12 & 0x1FF;

	let pml4 = mmu::phys_tokernel(vspace.pml4): *x86_64::pml4;
	if (pml4[pml4i] & pml4e::P != pml4e::P) {
		if (ct != ctype::PDPT) {
			return EL3PT;
		};
		let pdpt = object: *pdpt;
		if (pdpt.pml4 != 0) {
			return EBUSY;
		};
		pml4[pml4i] = pdpt.phys | pml4e::P | pml4e::U | pml4e::W;
		pdpt.vaddr = vaddr;
		pdpt.pml4 = vspace.pml4;
		return;
	} else if (ct == ctype::PDPT) {
		return EEXIST;
	};

	const pdptphys = (pml4[pml4i] & ~0x7FF): uintptr;
	let pdpt = mmu::phys_tokernel(pdptphys): *x86_64::pdpt;
	if (pdpt[pdpti] & pdpte::P != pdpte::P) {
		if (ct != ctype::PD) {
			return EL2PT;
		};
		let pd = object: *pd;
		if (pd.pml4 != 0) {
			return EBUSY;
		};
		pdpt[pdpti] = pd.phys | pdpte::P | pdpte::U | pdpte::W;
		pd.vaddr = vaddr;
		pd.pml4 = vspace.pml4;
		return;
	} else if (ct == ctype::PD) {
		return EEXIST;
	};

	const pdphys = (pdpt[pdpti] & ~0x7FF): uintptr;
	let pd = mmu::phys_tokernel(pdphys): *x86_64::pd;
	if (pd[pdi] & pde::P != pde::P) {
		if (ct != ctype::PT) {
			return EL1PT;
		};
		let pt = object: *pt;
		if (pt.pml4 != 0) {
			return EBUSY;
		};
		const pde = pt.phys | pde::P | pde::U | pde::W;
		pd[pdi] = pde & mmu::pde_mask;
		pt.vaddr = vaddr;
		pt.pml4 = vspace.pml4;
		return;
	} else if (ct == ctype::PT) {
		return EEXIST;
	};

	assert(ct == ctype::PAGE);
	const page = object: *page;
	if (page.pml4 != 0) {
		return EBUSY;
	};

	const ptphys = (pd[pdi] & ~0x7FF): uintptr;
	let pt = mmu::phys_tokernel(ptphys): *x86_64::pt;
	if (pt[pti] & pte::P != 0) {
		return EEXIST;
	};

	const pte = page.phys | pte::P | pte::U | map_flag_to_pte(flags)?;
	pt[pti] = pte & mmu::pte_mask;
	page.pml4 = vspace.pml4;
	page.vaddr = vaddr;

	arch::tlb_inval(vaddr);
};

// Updates the map flags for a page capability mapped into this vspace.
export fn vspace_remap(
	cap: *caps::capability,
	object: *caps::capability,
	flags: map_flag,
) (void | errno) = {
	const vspace = vspace_open(cap)?;
	if (!caps::istype(object, ctype::PAGE)) {
		return EINVALID;
	};

	sync::acquire(&vspace_lock, "vspace_remap: vspace_lock");
	defer sync::release(&vspace_lock);

	const page = object: *page;
	if (page.pml4 != vspace.pml4) {
		return EINVALID;
	};

	let entry = mmu::getpte(vspace.pml4, page.vaddr) as *x86_64::pte;
	*entry = page.phys | pte::P | pte::U | map_flag_to_pte(flags)?;
	// TODO: Use invpcid instead of invalidating the whole TLB for this page
	arch::tlb_inval(page.vaddr);
};

// Maps the given vspace onto this CPU.
export fn vspace_activate(cap: *caps::capability) (void | errno) = {
	const vspace = vspace_open(cap)?;
	let cpu = arch::getcpu();
	if (cpu.pml4 == vspace.pml4) {
		return;
	};
	cpu.pml4 = vspace.pml4;
	x86_64::wrcr3(vspace.pml4);
};

// Returns the physical address of the vspace's PML4.
export fn vspace_get_pml4(cap: *caps::capability) (uintptr | errno) = {
	return vspace_open(cap)?.pml4;
};

// Validates a range of userspace-provided addresses has a valid mapping.
export fn vspace_validate_user(
	cap: *caps::capability,
	vaddr: uintptr,
	length: size,
	flags: map_flag = map_flag::R,
) (void | errno) = {
	const vspace = vspace_open(cap)?;
	const flags = map_flag_to_pte(flags)!;
	for (let i = 0z; i < length; i += PAGESIZE) {
		const vaddr = vaddr + i: uintptr;
		const ent = match (mmu::getpte(vspace.pml4, vaddr)) {
		case let ent: *pte =>
			yield ent;
		case null =>
			return EFAULT;
		};
		if (*ent & pte::P == 0 || *ent & flags != flags) {
			return EFAULT;
		};
	};
};

export fn vspace_get_memory(cap: *caps::capability) *memory_header = {
	const vspace = vspace_open(cap)!;
	return memory_from_phys(vspace.pml4);
};

export const vspace_ctable = caps::ctable {
	copy = &vspace_copy,
	move = &caps::move_generic,
	destroy = &vspace_destroy,
};

fn vspace_copy(dest: *caps::cslot, src: const *caps::capability) (void | errno) = {
	const vspace = vspace_open(src)?;
	memory_ref(vspace.pml4)?;
	return caps::copy_generic(dest, src);
};

fn vspace_destroy(cap: *caps::capability) (void | errno) = {
	const vspace = vspace_open(cap)?;

	const mem = memory_from_phys(vspace.pml4);
	const locked = memory_lock(mem);
	defer memory_unlock(locked);

	return vspace_destroy_unlocked(locked, vspace);
};

fn vspace_destroy_unlocked(
	locked: *locked_memory_header,
	cap: *caps::capability,
) (void | errno) = {
	const vspace = vspace_open(cap)?;
	const refcount = memory_get_refcount(locked, vspace.pml4);

	if (refcount == 1) {
		// Cannot release final reference so long as the vspace is not
		// empty.
		let pml4 = mmu::phys_tokernel(vspace.pml4): *x86_64::pml4;

		sync::acquire(&vspace_lock, "vspace_destroy_unlocked: vspace_lock");
		defer sync::release(&vspace_lock);

		// Kernel is always mapped at 511
		for (let i = 0z; i < 511; i += 1) {
			if (pml4[i] & pml4e::P != 0) {
				return EBUSY;
			};
		};
	};

	memory_unref(locked, vspace.pml4);
};

fn vspace_open(cap: *caps::capability) (*vspace | errno) = {
	if (!caps::istype(cap, ctype::VSPACE)) {
		return EWRONGTYPE;
	};
	return cap: *vspace;
};

fn map_flag_to_pte(flags: map_flag) (pte | errno) = {
	let ent: pte = 0;
	if (flags & map_flag::W != 0) {
		if (flags & map_flag::X != 0) {
			return EINVALID; // W^X
		};
		ent |= pte::W;
	};
	if (flags & map_flag::X == 0) {
		ent |= pte::XD;
	};
	if (flags & map_flag::A != 0) {
		ent |= pte::A;
	};
	if (flags & map_flag::D != 0) {
		ent |= pte::D;
	};
	if (flags & map_flag::PWT != 0) {
		ent |= pte::PWT;
	};
	if (flags & map_flag::PCD != 0) {
		ent |= pte::PCD;
	};
	return ent & mmu::pte_mask;
};
