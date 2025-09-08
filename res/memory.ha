use arch;
use arch::{PAGESIZE};
use bytes;
use caps;
use caps::{ctype};
use log;

export type memory = struct {
	caps::capability,
	// Total number of pages
	pages: uint,
	// Physical memory address
	base: uintptr,
};

static assert(size(memory) <= size(caps::cslot));

export type memory_header = struct {
	pages_used: uint,
	min_free_page: uint,
	bitmap: []u8,
};

// Initializes a memory capability for a given physical address.
export fn memory_initphys(
	cslot: *caps::cslot,
	phys: uintptr,
	pages: uint,
) *caps::capability = {
	assert(pages > 1); // TODO: Bubble up an error?

	let cslot = cslot: *memory;
	*cslot = memory {
		header = ctype::MEMORY,
		base = phys,
		pages = pages,
		...
	};

	log::printfln("Initializing memory bitmap at {:x} ({} pages)", phys, pages);

	// Bitmap length in bytes
	// TODO: May consider replacing this with a buddy allocator
	const bitmap_bytes =
		if (pages % 8 == 0) pages / 8
		else pages / 8 + 1;
	let header = arch::phys_tokernel(phys): *memory_header;
	let bitmap = arch::phys_tokernel(phys + size(memory_header)): *[*]u8;
	let bitmap = bitmap[..bitmap_bytes];
	bytes::zero(bitmap);
	header.bitmap = bitmap;

	// Total overhead
	const overhead = bitmap_bytes + size(memory_header);
	const overhead_pages =
		if (overhead % PAGESIZE == 0) overhead / PAGESIZE
		else overhead / PAGESIZE + 1;
	assert(overhead_pages <= pages);
	const overhead_pages = overhead_pages: uint;

	// Mark overhead as in use
	for (let i = 0z; i < overhead_pages; i += 1) {
		bitmap[i / 8] |= (1 << (i % 8)): u8;
	};

	return cslot;
};
