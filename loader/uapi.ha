use caps;
use res;
use mmu;
use uapi;
use uapi::{map_flag};

// Allocates, maps, and partially initializes the bootinfo structure.
fn bootinfo_init(ld: *loader, temp_bi: *uapi::bootinfo) *uapi::bootinfo = {
	let bootinfo_range = uapi::cap_range { ... };
	cap_range_begin(ld, &bootinfo_range);
	defer cap_range_end(ld);

	let (_, page_slot) = cap_alloc(ld);
	const page = res::page_init(page_slot, ld.memory)!;
	res::vspace_map(ld.vspace, uapi::INIT_BOOTINFO_ADDR, page, map_flag::W)!;

	let info = uapi::INIT_BOOTINFO_ADDR: *uapi::bootinfo;
	*info = *temp_bi;
	info.bootinfo = bootinfo_range;
	arch_bootinfo_init(ld, info);
	return info;
};

// Reserves space in the bootinfo page, e.g. for the argument vector.
export fn bootinfo_alloc(ld: *loader, bytes: size) []u8 = {
	// TODO: Allow bootinfo size to exceed one page
	assert(ld.bootinfo_size + bytes <= mmu::PAGESIZE);
	const base = ld.bootinfo: *[*]u8;
	const start = ld.bootinfo_size;
	const end = ld.bootinfo_size + bytes;
	defer ld.bootinfo_size += bytes;
	return base[start..end];
};
