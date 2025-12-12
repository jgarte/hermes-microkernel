use bytes;
use errors::{errno};
use format::elf;
use format::elf::{pf};
use log;
use mmu;
use res;
use strings;
use uapi;
use uapi::{map_flag};

// Loads the user image into the init task's vspace and prepares the stack,
// command line, entry point, etc.
export fn load(
	ld: *loader,
	image: []u8,
) (void | errno) = {
	log::printfln("Starting init with cmdline: {}", ld.ctx.cmdline);

	// Load the command line and set up a stack
	let argv = bootinfo_alloc(ld, len(ld.ctx.cmdline)): *[*]u8;
	argv[..len(ld.ctx.cmdline)] = strings::toutf8(ld.ctx.cmdline);
	prepare_stack(ld)?;

	// Load the user image
	load_uimage(ld, image)?;
};

fn load_uimage(
	ld: *loader,
	image: []u8,
) (void | errno) = {
	cap_range_begin(ld, &ld.bootinfo.userimage);
	defer cap_range_end(ld);

	const iter = iter_loadable(ld.header);
	for (const phdr => loadable_next(&iter)) {
		const p_vaddr = phdr.p_vaddr: uintptr;
		const p_memsz = phdr.p_memsz: size;
		const p_filesz = phdr.p_filesz: size;

		assert(p_vaddr % mmu::PAGESIZE == 0);
		let npage = p_memsz / mmu::PAGESIZE;
		if (p_memsz % mmu::PAGESIZE != 0) {
			npage += 1;
		};

		let vaddr = p_vaddr;
		let cap_base: u32 = ~0;
		for (let i = 0z; i < npage; i += 1) {
			const (addr, cslot) = cap_alloc(ld);
			if (cap_base == ~0) {
				cap_base = addr;
			};

			const page = res::page_init(cslot, ld.memory)?;
			res::vspace_map(ld.vspace, vaddr, page, map_flag::W)?;
			vaddr += mmu::UPAGESIZE;
		};

		let dest = p_vaddr: *[*]u8;
		const src = &(ld.header: *[*]u8)[phdr.p_offset]: *[*]u8;
		dest[..p_filesz] = src[..p_filesz];

		for (let i = 0u32; i < npage: u32; i += 1) {
			const caddr = cap_base + i;
			const page = res::cspace_resolve(ld.cspace, caddr)!;
			const flags = phdr_map_flags(phdr);
			res::vspace_remap(ld.vspace, page, flags)!;
		};
	};

	arch_load_uimage(ld)?;
};

fn phdr_map_flags(phdr: *elf::phdr64) map_flag = {
	let flags: map_flag = 0;
	if (phdr.p_flags & pf::W != 0) {
		flags |= map_flag::W;
	};
	if (phdr.p_flags & pf::X != 0) {
		flags |= map_flag::X;
	};
	return flags;
};

fn prepare_stack(ld: *loader) (void | errno) = {
	cap_range_begin(ld, &ld.bootinfo.stack);
	defer cap_range_end(ld);

	let vaddr = uapi::INIT_STACK_ADDR - mmu::UPAGESIZE;
	for (let i = 0z; i < uapi::INIT_STACK_SIZE / mmu::PAGESIZE; i += 1) {
		const (_, cslot) = cap_alloc(ld);
		const page = res::page_init(cslot, ld.memory)?;
		res::vspace_map(ld.vspace, vaddr, page, map_flag::W)?;
		vaddr -= mmu::UPAGESIZE;
	};
};

fn sanity_check(header: *elf::header64) void = {
	if (!bytes::equal(header.e_ident[..len(elf::MAGIC)], elf::MAGIC)) {
		abort("loader: invalid ELF file (bad magic)");
	};
	if (header.e_type != elf::elf_type::EXEC) {
		abort("loader: not an executable");
	};
	if (header.e_machine != elf::TARGET_MACHINE) {
		abort("loader: binary for wrong target");
	};
};

type elf_iterator = struct {
	phdrs: *[*]elf::phdr64,
	phnum: uint,
	next: uint,
};

fn iter_loadable(image: *elf::header64) elf_iterator = {
	let phdrs = (image: uintptr + image.e_phoff: uintptr): *[*]elf::phdr64;
	return elf_iterator {
		phdrs = phdrs,
		phnum = image.e_phnum,
		next = 0,
	};
};

fn loadable_next(iter: *elf_iterator) (*elf::phdr64 | done) = {
	for (iter.next < iter.phnum; iter.next += 1) {
		const ph = &iter.phdrs[iter.next];
		if (ph.p_type != elf::pt::LOAD) {
			continue;
		};
		iter.next += 1;
		return ph;
	};
	return done;
};
