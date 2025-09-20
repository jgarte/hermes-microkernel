use arch::x86_64::{pml4, pml4e, pdpt, pdpte, pd, pde, pt, pte};

// Gets the PML4 entry associated with a virtual address in this PML4.
export fn getpml4e(
	table: uintptr,
	vaddr: uintptr,
) *pml4e = {
	const pml4i = vaddr >> 39 & 0x1FF;
	let pml4 = phys_tokernel(table): *pml4;
	return &pml4[pml4i];
};

// Gets the PDPT entry associated with a virtual address in this PML4.
export fn getpdpte(
	table: uintptr,
	vaddr: uintptr,
) nullable *pdpte = {
	const pdpti = vaddr >> 30 & 0x1FF;
	let pml4 = getpml4e(table, vaddr);
	if (*pml4 & pml4e::P == 0) {
		return null;
	};
	const pdptphys = (*pml4 & ~0x7FF): uintptr;
	let pdpt = phys_tokernel(pdptphys): *pdpt;
	return &pdpt[pdpti];
};

// Gets the PD entry associated with a virtual address in this PML4.
export fn getpde(
	table: uintptr,
	vaddr: uintptr,
) nullable *pde = {
	const pdi = vaddr >> 21 & 0x1FF;
	let pdpt = match (getpdpte(table, vaddr)) {
	case let pdpt: *pdpte =>
		yield pdpt;
	case null =>
		return null;
	};
	if (*pdpt & pdpte::P == 0) {
		return null;
	};
	const pdphys = (*pdpt & ~0x7FF): uintptr;
	let pd = phys_tokernel(pdphys): *pd;
	return &pd[pdi];
};

// Gets the PT entry associated with a virtual address in this PML4.
export fn getpte(
	table: uintptr,
	vaddr: uintptr,
) nullable *pte = {
	const pti = vaddr >> 12 & 0x1FF;
	let pd = match (getpde(table, vaddr)) {
	case let pd: *pde =>
		yield pd;
	case null =>
		return null;
	};
	if (*pd & pde::P == 0) {
		return null;
	};
	const ptphys = (*pd & ~0x7FF): uintptr;
	let pt = phys_tokernel(ptphys): *pt;
	return &pt[pti];
};
