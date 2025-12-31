use boot;
use boot::{mtype};
use log;
use mmu::{PAGESIZE, UPAGESIZE};
use res;
use sort;
use uapi;

def MAX_RESERVED_REGION = 32;

export type mmio_reservation = struct {
	phys: uintptr,
	pages: size,
};

let _mmio_reserved: [MAX_RESERVED_REGION]mmio_reservation = [@undefined...];
let mmio_reserved = _mmio_reserved[..0];

// Initializes MMIO regions.
export fn mmio_init(ld: *loader, ctx: *boot::context) void = {
	arch_mmio_init(ctx);

	// Reserve all memory areas of non-MMIO types
	for (const area &.. ctx.mmap) {
		switch (area.mtype) {
		case mtype::ACPI_NVS, mtype::ACPI_RECLAIM =>
			continue;
		case =>
			if (area.phys >= 0x100000) {
				mmio_region_reserve(area.phys, area.pages);
			};
		};
	};

	// TODO: Normalize reserved regions (merge adjacent etc)

	let nmmio = 0z;
	let bootinfo = &ld.bootinfo;
	let iter = mmio_iter();
	for (const (phys, pages) => mmio_next(&iter)) {
		nmmio += 1;
	};

	let mmio_descs = bootinfo_alloc(ld,
		size(uapi::memory_desc) * nmmio): *[*]uapi::memory_desc;
	bootinfo.mmio_info = mmio_descs[..nmmio][..0];
	let mmio_descs = &bootinfo.mmio_info;

	cap_range_begin(ld, &bootinfo.mmio);
	defer cap_range_end(ld);

	iter = mmio_iter();
	for (const (phys, pages) => mmio_next(&iter)) {
		static append(mmio_descs, uapi::memory_desc {
			phys = phys,
			pages = pages,
		})!;

		let (_, cslot) = cap_alloc(ld);
		res::mmio_init_from_phys(cslot, phys, pages);
	};
};

type mmio_iterator = struct {
	phys: uintptr,
	resv: size,
};

fn mmio_iter() mmio_iterator = {
	return mmio_iterator {
		phys = 0,
		resv = 0,
	};
};

fn mmio_next(iter: *mmio_iterator) ((uintptr, size) | done) = {
	for (iter.resv < len(mmio_reserved)) {
		const resv = &mmio_reserved[iter.resv];
		defer iter.resv += 1;
		const min = resv.phys;
		const max = min + (resv.pages * PAGESIZE): uintptr;
		defer iter.phys = max;

		if (iter.phys >= min) {
			continue;
		};

		const pages = ((min - iter.phys) / UPAGESIZE): size;
		return (iter.phys, pages);
	};

	if (iter.phys >= USER_PHYS_TOP) {
		return done;
	};

	const phys = iter.phys;
	const pages = ((USER_PHYS_TOP - iter.phys) / UPAGESIZE): size;
	iter.phys = USER_PHYS_TOP;
	return (phys, pages);
};

// Reserves a region of physical memory for kernel use.
export fn mmio_region_reserve(phys: uintptr, pages: size) void = {
	assert(len(mmio_reserved) < MAX_RESERVED_REGION);
	const region = mmio_reservation {
		phys = phys,
		pages = pages,
	};
	const n = sort::lbisect(mmio_reserved, size(mmio_reservation),
		&region, &mmio_reservation_cmp);
	static insert(mmio_reserved[n], region)!;
};

fn mmio_reservation_cmp(a: const *opaque, b: const *opaque) int = {
	const a = a: *mmio_reservation;
	const b = b: *mmio_reservation;
	if (a.phys < b.phys) {
		return -1;
	} else if (a.phys > b.phys) {
		return 1;
	} else {
		return 0;
	};
};
