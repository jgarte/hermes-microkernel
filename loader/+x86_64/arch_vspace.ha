use arch::x86_64;
use format::elf;
use res;
use mmu;
use uapi;
use uapi::{map_flag};

fn arch_prepare_vspace(ld: *loader, bi: *uapi::bootinfo) void = {
	const image = ld.header;
	map_tables(ld, image, &bi.pdpt, &map_pdpt);
	map_tables(ld, image, &bi.pd, &map_pd);
	map_tables(ld, image, &bi.pt, &map_pt);
};

type mapfunc = fn(ld: *loader, vaddr: uintptr) void;

fn map_tables(
	ld: *loader,
	image: *elf::header64,
	range: *uapi::cap_range,
	func: *mapfunc,
) void = {
	cap_range_begin(ld, range);
	defer cap_range_end(ld);

	// Map loadable ELF headers
	const iter = iter_loadable(image);
	for (const phdr => loadable_next(&iter)) {
		let npage = phdr.p_memsz: size / mmu::PAGESIZE;
		if (phdr.p_memsz: size % mmu::PAGESIZE != 0) {
			npage += 1;
		};
		let vaddr = phdr.p_vaddr: uintptr;
		for (let i = 0z; i < npage; i += 1) {
			func(ld, vaddr);
			vaddr += mmu::UPAGESIZE;
		};
	};

	// Map tables for bootinfo page
	func(ld, uapi::INIT_STACK_ADDR);

	// Map tables for stack pages
	let base = uapi::INIT_STACK_ADDR - mmu::UPAGESIZE;
	for (let i = 0z; i < uapi::INIT_STACK_SIZE / mmu::PAGESIZE; i += 1) {
		func(ld, base);
		base -= mmu::UPAGESIZE;
	};

	// Map tables for boot modules
	let maddr = uapi::INIT_STACK_ADDR + mmu::UPAGESIZE;
	for (let mod &.. ld.ctx.mods) {
		for (let n = 0z; n < mod.length; n += mmu::PAGESIZE) {
			func(ld, maddr);
			maddr += mmu::UPAGESIZE;
		};
	};
};

fn map_pdpt(ld: *loader, vaddr: uintptr) void = {
	const pml4 = res::vspace_get_pml4(ld.vspace)!;
	const pml4e = mmu::getpml4e(pml4, vaddr);
	if (*pml4e != 0) {
		return;
	};
	const (_, cslot) = cap_alloc(ld);
	const pdpt = res::pdpt_init(cslot, ld.memory)!;
	res::vspace_map(ld.vspace, vaddr, pdpt, map_flag::W)!;
};

fn map_pd(ld: *loader, vaddr: uintptr) void = {
	const pml4 = res::vspace_get_pml4(ld.vspace)!;
	const pdpte = mmu::getpdpte(pml4, vaddr);
	if (*(pdpte as *x86_64::pdpte) != 0) {
		return;
	};
	const (_, cslot) = cap_alloc(ld);
	const pd = res::pd_init(cslot, ld.memory)!;
	res::vspace_map(ld.vspace, vaddr, pd, map_flag::W)!;
};

fn map_pt(ld: *loader, vaddr: uintptr) void = {
	const pml4 = res::vspace_get_pml4(ld.vspace)!;
	const pde = mmu::getpde(pml4, vaddr);
	if (*(pde as *x86_64::pde) != 0) {
		return;
	};
	const (_, cslot) = cap_alloc(ld);
	const pt = res::pt_init(cslot, ld.memory)!;
	res::vspace_map(ld.vspace, vaddr, pt, map_flag::W)!;
};
