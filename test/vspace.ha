use errors::{errno, EL1PT, EL2PT, EL3PT};
use hermes;
use uapi;
use uapi::{ctype, map_flag};

// Stores capabilities and state associated with a vspace.
export type vspace = struct {
	brk: uintptr,
	cap: uapi::caddr,
	l1pt: uapi::caddr,
	l2pt: uapi::caddr,
	l3pt: uapi::caddr,
};

export let vspace_self = vspace {
	brk = INIT_BRK,
	cap = uapi::INIT_CADDR_VSPACE,
	...
};

// Initializes a new [[vspace]].
export fn vspace_init(cap: uapi::caddr = ~0) (vspace | errno) = {
	if (cap == ~0) {
		cap = memory_alloc(ctype::VSPACE)?;
	};
	return vspace {
		brk = INIT_BRK,
		cap = cap,
		...
	};
};

// Destroys capabilities associated with a [[vspace]].
export fn vspace_finish(vspace: *vspace) void = {
	if (vspace.l1pt != 0) {
		hermes::destroy(vspace.l1pt)!;
	};
	if (vspace.l2pt != 0) {
		hermes::destroy(vspace.l2pt)!;
	};
	if (vspace.l3pt != 0) {
		hermes::destroy(vspace.l3pt)!;
	};
};

// Maps a page into the current vspace.
export fn mmap(
	page: uapi::caddr,
	flags: map_flag,
	vaddr: uintptr = 0,
) (*opaque | errno) = {
	return vspace_mmap(&vspace_self, page, flags, vaddr);
};

// Maps a page into a vspace.
export fn vspace_mmap(
	vspace: *vspace,
	page: uapi::caddr,
	flags: map_flag,
	vaddr: uintptr = 0,
) (*opaque | errno) = {
	let update_brk = false;
	if (vaddr == 0) {
		vaddr = vspace.brk;
		update_brk = true;
	};
	for (true) {
		const err = match (hermes::vspace_map(vspace.cap,
			vaddr, page, flags)) {
		case void =>
			if (update_brk) {
				vspace.brk += uapi::PAGESIZE;
			};
			return vaddr: *opaque;
		case let err: errno =>
			yield err;
		};

		let (ctype, addr) = switch (err) {
		case EL1PT =>
			yield (uapi::page_table_types[0], &vspace.l1pt);
		case EL2PT =>
			yield (uapi::page_table_types[1], &vspace.l2pt);
		case EL3PT =>
			yield (uapi::page_table_types[2], &vspace.l3pt);
		case =>
			return err;
		};

		const table = memory_alloc(ctype)?;
		hermes::vspace_map(vspace.cap, vaddr, table)?;
		*addr = table;
	};
};
