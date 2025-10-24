use bytes;
use caps;
use caps::{ctype};
use errors::{errno, EWRONGTYPE, EINVALID, ENOMEM, ERANGE};
use log;
use mmu;
use mmu::{PAGESIZE, UPAGESIZE};
use sync;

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
	lock: sync::spinlock,
	base: uintptr,
	next: nullable *memory_header,
	bitmap: []u8,
	refcounts: []u8,
};

let memory_list: nullable *memory_header = null;
let memory_list_lock = sync::SPINLOCK_INIT;

export const memory_ctable = caps::ctable {
	move = &caps::move_generic,
	// TODO: memory might not use copy_generic if it's derived from another
	// memory capability and has to be refcounted
	copy = &caps::copy_generic,
	...
};

// Initializes a memory capability for a given physical address.
export fn memory_init_from_phys(
	cslot: *caps::cslot,
	phys: uintptr,
	pages: uint,
) *caps::capability = {
	assert(pages > 1, "memory_init_from_phys: not enough pages");

	let cslot = cslot: *memory;
	*cslot = memory {
		header = ctype::MEMORY,
		base = phys,
		pages = pages,
	};

	log::printfln("Initializing memory bitmap at {:x} ({} pages)", phys, pages);

	// Bitmap length in bytes
	// TODO: May consider replacing this with a buddy allocator
	const bitmap_bytes =
		if (pages % 8 == 0) pages / 8
		else pages / 8 + 1;
	let header = mmu::phys_tokernel(phys): *memory_header;
	let ptr = phys + size(memory_header): uintptr;
	header.base = phys;

	let bitmap = mmu::phys_tokernel(ptr): *[*]u8;
	let bitmap = bitmap[..bitmap_bytes];
	bytes::zero(bitmap);
	header.bitmap = bitmap;
	ptr += bitmap_bytes: uintptr;

	let refcounts = mmu::phys_tokernel(ptr): *[*]u8;
	let refcounts = refcounts[..pages];
	bytes::zero(refcounts);
	header.refcounts = refcounts;
	ptr += len(refcounts): uintptr;

	// Total overhead
	const overhead = (ptr - phys): size;
	const overhead_pages =
		if (overhead % PAGESIZE == 0) overhead / PAGESIZE
		else overhead / PAGESIZE + 1;
	assert(overhead_pages <= pages);
	const overhead_pages = overhead_pages: uint;

	// Mark overhead as in use
	for (let i = 0z; i < overhead_pages; i += 1) {
		bitmap[i / 8] |= (1 << (i % 8)): u8;
	};

	sync::acquire(&memory_list_lock);
	header.next = memory_list;
	memory_list = header;
	sync::release(&memory_list_lock);

	return cslot;
};

// Allocates page(s) from a memory capability. Returns a physical address.
export fn memory_alloc(
	mem: *caps::capability,
	npage: uint = 1,
	zero: bool = true,
) (uintptr | errno) = {
	let (mem, header) = memory_open(mem)?;
	sync::acquire(&header.lock);
	defer sync::release(&header.lock);

	if (mem.pages - header.pages_used < npage) {
		return ENOMEM;
	};

	let i = header.min_free_page;
	for (i < mem.pages; i += 1) {
		let avail = true;
		for (let j = 0z; j < npage; j += 1) {
			const ix = (i + j) / 8;
			const shift = ((i + j) % 8): u8;
			avail &&= (header.bitmap[ix] >> shift) & 1 == 0;
		};

		if (avail) {
			break;
		};
	};
	if (i >= mem.pages) {
		return ENOMEM;
	};

	const base = mem.base + i * UPAGESIZE;
	for (let j = 0z; j < npage; j += 1) {
		const ix = (i + j) / 8;
		const shift = ((i + j) % 8): u8;
		header.bitmap[ix] |= 1 << shift;
		header.refcounts[i + j] = 1;
	};

	header.pages_used += npage;
	header.min_free_page = i + npage;

	if (zero) {
		let data = mmu::phys_tokernel(base): *[*]u8;
		bytes::zero(data[..npage * PAGESIZE]);
	};
	return base;
};

// Increments the reference count for a segment of physical memory. If the
// maximum number of references is exceeded, returns ERANGE.
//
// The caller must hold a lock on the memory header via [[memory_lock]].
export fn memory_ref_range(
	mem: *memory_header,
	phys: uintptr,
	length: size,
) (void | errno) = {
	assert(phys + (length * PAGESIZE): uintptr <
		mem.base + (len(mem.refcounts) * PAGESIZE): uintptr,
		"memory_ref_range: invalid range (length exceeds memory size)");

	const max = phys + (length * PAGESIZE): uintptr;
	for (let addr = phys; addr < max; addr += UPAGESIZE) {
		const i = ((addr - mem.base) / UPAGESIZE): size;
		if (mem.refcounts[i] < 255) {
			mem.refcounts[i] += 1;
			continue;
		};

		// Roll back changes and return ERANGE
		addr -= UPAGESIZE;
		for (addr >= phys; addr -= UPAGESIZE) {
			const i = ((addr - mem.base) / UPAGESIZE): size;
			mem.refcounts[i] -= 1;
		};

		return ERANGE;
	};
};

// Decrements the reference count for a segment of physical memory. Returns the
// number of reclaimed pages.
//
// The caller must hold a lock on the memory header via [[memory_lock]]. The
// freed memory can continue to be used by the caller until the lock is
// released.
export fn memory_unref_range(
	mem: *memory_header,
	phys: uintptr,
	length: size,
) (uint | errno) = {
	assert(phys + (length * PAGESIZE): uintptr <
		mem.base + (len(mem.refcounts) * PAGESIZE): uintptr,
		"memory_unref_range: invalid range (length exceeds memory size)");

	let nreclaim = 0u;
	const max = phys + (length * PAGESIZE): uintptr;
	for (let addr = phys; addr < max; addr += UPAGESIZE) {
		const ix = ((addr - mem.base) / UPAGESIZE): uint;
		assert(mem.refcounts[ix] != 0, "memory_unref_range: attempted to unref page with no references");
		if (mem.refcounts[ix] != 0) {
			continue;
		};

		// Return page to the allocator
		const bitmap_ix = ix / 8;
		const bitmap_shift = (ix % 8): u8;
		mem.bitmap[ix] &= ~(1 << bitmap_shift);

		if (mem.min_free_page > ix) {
			mem.min_free_page = ix;
		};

		nreclaim += 1;
	};

	mem.pages_used -= nreclaim;
	return nreclaim;
};

// Increments the reference count for a page of physical memory. If the
// maximum number of references is exceeded, returns ERANGE.
//
// The caller must hold a lock on the memory header via [[memory_lock]].
export fn memory_ref(mem: *memory_header, phys: uintptr) (void | errno) = {
	assert(phys % UPAGESIZE == 0);
	return memory_ref_range(mem, phys, PAGESIZE);
};

// Decrements the reference count for a page of physical memory. Returns true if
// the reference count became zero and the memory was reclaimed.
//
// The caller must hold a lock on the memory header via [[memory_lock]]. The
// freed memory can continue to be used by the caller until the lock is
// released.
export fn memory_unref(mem: *memory_header, phys: uintptr) (bool | errno) = {
	assert(phys % UPAGESIZE == 0);
	return memory_unref_range(mem, phys, PAGESIZE)? == 1;
};

// Looks up the [[memory_header]] which owns a given physical address.
export fn memory_from_phys(phys: uintptr) *memory_header = {
	sync::acquire(&memory_list_lock);
	defer sync::release(&memory_list_lock);

	let best: nullable *memory_header = null;
	for (let hdr = memory_list; hdr != null; hdr = (hdr: *memory_header).next) {
		const hdr = hdr: *memory_header;
		const min = hdr.base;
		const max = hdr.base + (len(hdr.refcounts) * PAGESIZE): uintptr;
		const present = phys >= min && phys < max;
		match (best) {
		case let prev: *memory_header =>
			// If there are fewer pages in hdr than the last best
			// candidate, then hdr is a descendant of "best" (and
			// therefore is the more proximate owner of the physical
			// address in question).
			if (len(prev.refcounts) > len(hdr.refcounts)) {
				best = hdr;
			};
		case null =>
			best = hdr;
		};
	};

	assert(best != null, "memory_from_phys: unknown physical address");
	return best: *memory_header;
};

// Acquires a lock on this memory header. See [[memory_unlock]] to unlock.
export fn memory_lock(hdr: *memory_header) void = {
	sync::acquire(&hdr.lock);
};

// Releases the lock on this memory header.
export fn memory_unlock(hdr: *memory_header) void = {
	sync::release(&hdr.lock);
};

fn memory_open(cap: *caps::capability) ((*memory, *memory_header) | errno) = {
	if (caps::get_type(cap) != ctype::MEMORY) {
		return EWRONGTYPE;
	};
	const mem = cap: *memory;
	const header = mmu::phys_tokernel(mem.base): *memory_header;
	return (mem, header);
};
