use errors::{errno, ENOMEM};
use hermes;
use rt;
use test;
use uapi;
use uapi::{ctype, map_flag, PAGESIZE};

export const RSDP_SIG: [_]u8 = ['R', 'S', 'D', ' ', 'P', 'T', 'R'];

def MMIO_REGION_MAX: size = 256;

type mmio_region = struct {
	cap: uapi::caddr,
	phys: uintptr,
	watermark: uintptr,
	pages: size,
};

let _mmio_regions: [MMIO_REGION_MAX]mmio_region = [@undefined...];
let mmio_regions = _mmio_regions[..0];

@init fn init() void = {
	let addr = rt::bootinfo.mmio.start;
	for (let desc &.. rt::bootinfo.mmio_info) {
		if (len(mmio_regions) >= MMIO_REGION_MAX) {
			break;
		};
		static append(mmio_regions, mmio_region {
			cap = addr,
			phys = desc.phys,
			pages = desc.pages,
			watermark = 0,
		})!;
		addr += 1;
	};
};

fn mmio_get_region(phys: uintptr) nullable *mmio_region = {
	for (const region &.. mmio_regions) {
		const min = region.phys + region.watermark;
		const max = region.phys + (region.pages * PAGESIZE): uintptr;
		if (phys >= min && phys < max) {
			return region;
		};
	};
	return null;
};

fn mmio_mmap(phys: uintptr, npage: size, flags: map_flag) (uintptr | errno) = {
	let region = match (mmio_get_region(phys)) {
	case let region: *mmio_region =>
		yield region;
	case null =>
		return ENOMEM;
	};
	const min = region.phys + region.watermark;
	const max = region.phys + (region.pages * PAGESIZE): uintptr;

	assert(min <= phys, "Double mmio allocation");
	assert(min + (npage * PAGESIZE): uintptr <= max,
		"MMIO mapping crosses MMIO region boundary");

	if (min < phys) {
		const off = (phys - min): size;
		const off_pages = off / PAGESIZE;
		const new = test::capalloc();
		hermes::mmio_alloc(region.cap, new, ctype::MMIO, off_pages)?;
		static append(mmio_regions, mmio_region {
			cap = new,
			phys = region.phys,
			pages = off_pages,
			watermark = 0,
		})!;
		region.watermark += off: uintptr;
	};

	let vaddr: uintptr = 0;
	for (npage > 0; npage -= 1) {
		const page = test::capalloc();
		hermes::mmio_alloc(region.cap, page, ctype::PAGE)?;
		region.watermark += PAGESIZE;
		let ptr = test::mmap(page, flags)?: uintptr;
		if (vaddr == 0) {
			vaddr = ptr;
		};
	};

	return vaddr;
};

@test fn mmio::map_acpi() void = {
	const rsdp_addr = rt::bootinfo.rsdp;
	const rsdp_page = rsdp_addr & ~(PAGESIZE - 1);
	const rsdp = mmio_mmap(rsdp_page, 1, map_flag::R)!
		+ (rsdp_addr & (PAGESIZE - 1));
	assert(rsdp_valid(rsdp), "Unable to locate ACPI tables");
};

fn rsdp_valid(addr: uintptr) bool = {
	let bytes = addr: *[*]u8;
	let valid = true;
	for (let i = 0z; i < len(RSDP_SIG); i += 1) {
		if (bytes[i] != RSDP_SIG[i]) {
			valid = false;
			break;
		};
	};
	return valid;
};
