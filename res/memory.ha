use bytes;
use caps;
use errors::{errno, EWRONGTYPE, EINVALID, ENOMEM, ERANGE, EBUSY};
use log;
use mmu;
use mmu::{PAGESIZE, UPAGESIZE};
use sync;
use types;
use uapi::{ctype};

export type memory = struct {
	caps::capability,
	base: uintptr,
};

static assert(size(memory) <= size(caps::cslot));

export type memory_header = struct {
	is_bootstrap: bool,
	pages_used: uint,
	min_free_page: uint,
	lock: sync::spinlock,
	base: uintptr,
	link: types::list,
	bitmap: []u8,
	refcounts: []u8,
};

export type locked_memory_header = memory_header;

let memory_list = types::list { ... };
let memory_list_lock = sync::SPINLOCK_INIT;

// Initializes a memory capability for a given physical address.
export fn memory_init_from_phys(
	cslot: *caps::cslot,
	phys: uintptr,
	pages: uint,
	is_bootstrap: bool = true,
) *caps::capability = {
	assert(pages > 1, "memory_init_from_phys: not enough pages");

	let cslot = cslot: *memory;
	*cslot = memory {
		header = ctype::MEMORY,
		base = phys,
	};

	if (is_bootstrap) {
		log::printfln("Initializing memory bitmap at {:x} ({} pages)", phys, pages);
	};

	// Bitmap length in bytes
	// TODO: May consider replacing this with a buddy allocator
	const bitmap_bytes =
		if (pages % 8 == 0) pages / 8
		else pages / 8 + 1;
	let header = mmu::phys_tokernel(phys): *memory_header;
	let ptr = phys + size(memory_header): uintptr;
	bytes::zero(header: *[size(memory_header)]u8);
	header.base = phys;
	header.is_bootstrap = is_bootstrap;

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
	header.pages_used = overhead_pages;

	sync::acquire(&memory_list_lock, "memory_init_from_phys: memory_list_lock");
	memory_link(&memory_list, header);
	sync::release(&memory_list_lock);

	return cslot;
};

// Allocates a new memory capability.
export fn memory_init(
	cslot: *caps::cslot,
	mem: *caps::capability,
	npage: uint,
) (*caps::capability | errno) = {
	if (npage <= 1) {
		return ERANGE;
	};

	const phys = memory_alloc(mem, npage)?;
	return memory_init_from_phys(cslot, phys, npage, false);
};

// Allocates page(s) from a memory capability. Returns a physical address.
export fn memory_alloc(
	mem: *caps::capability,
	npage: uint = 1,
	zero: bool = true,
) (uintptr | errno) = {
	let header = memory_open(mem)?;
	sync::acquire(&header.lock, "memory_alloc: header.lock");
	defer sync::release(&header.lock);

	if (memory_get_free_pages(mem)? < npage) {
		return ENOMEM;
	};

	let i = header.min_free_page;
	for (i < len(header.refcounts); i += 1) {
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
	if (i >= len(header.refcounts)) {
		return ENOMEM;
	};

	const base = header.base + i * UPAGESIZE;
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

// Returns the number of pages free in this memory capability.
export fn memory_get_free_pages(mem: *caps::capability) (uint | errno) = {
	let header = memory_open(mem)?;
	return (len(header.refcounts) - header.pages_used): uint;
};

// Increments the reference count for a segment of physical memory. If the
// maximum number of references is exceeded, returns ERANGE.
//
// Acquires a lock on the relevant memory capability.
export fn memory_ref_range(
	phys: uintptr,
	pages: size,
) (void | errno) = {
	const mem = memory_from_phys(phys);
	assert(phys + (pages * PAGESIZE): uintptr <
		mem.base + (len(mem.refcounts) * PAGESIZE): uintptr,
		"memory_ref_range: invalid range (length exceeds memory size)");

	sync::acquire(&mem.lock, "memory_ref_range: header.lock");
	defer sync::release(&mem.lock);

	const max = phys + (pages * PAGESIZE): uintptr;
	for (let addr = phys; addr < max; addr += UPAGESIZE) {
		const ix = ((addr - mem.base) / UPAGESIZE): size;
		if (mem.refcounts[ix] < 255) {
			mem.refcounts[ix] += 1;
			continue;
		};

		// Roll back changes and return ERANGE
		addr -= UPAGESIZE;
		for (addr >= phys; addr -= UPAGESIZE) {
			const ix = ((addr - mem.base) / UPAGESIZE): size;
			mem.refcounts[ix] -= 1;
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
	mem: *locked_memory_header,
	phys: uintptr,
	pages: size,
) uint = {
	assert(phys + (pages * PAGESIZE): uintptr <=
		mem.base + (len(mem.refcounts) * PAGESIZE): uintptr,
		"memory_unref_range: invalid range (length exceeds memory size)");

	let nreclaim = 0u;
	const max = phys + (pages * PAGESIZE): uintptr;
	for (let addr = phys; addr < max; addr += UPAGESIZE) {
		const ix = ((addr - mem.base) / UPAGESIZE): uint;
		assert(mem.refcounts[ix] != 0, "memory_unref_range: attempted to unref page with no references");

		mem.refcounts[ix] -= 1;
		if (mem.refcounts[ix] != 0) {
			continue;
		};

		// Return page to the allocator
		const bitmap_ix = ix / 8;
		const bitmap_shift = (ix % 8): u8;
		mem.bitmap[bitmap_ix] &= ~(1 << bitmap_shift);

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
// Acquires a lock on the relevant memory range.
export fn memory_ref(phys: uintptr) (void | errno) = {
	assert(phys % UPAGESIZE == 0);
	return memory_ref_range(phys, 1);
};

// Decrements the reference count for a page of physical memory. Returns true if
// the reference count became zero and the memory was reclaimed.
//
// The caller must hold a lock on the memory header via [[memory_lock]]. The
// freed memory can continue to be used by the caller until the lock is
// released.
export fn memory_unref(mem: *locked_memory_header, phys: uintptr) bool = {
	assert(phys % UPAGESIZE == 0);
	return memory_unref_range(mem, phys, 1) == 1;
};

// Returns the reference count for a given page-aligned physical memory address.
//
// The caller must hold a lock on the memory header via [[memory_lock]]. The
// reference count remains accurate until the lock is released.
export fn memory_get_refcount(
	mem: *locked_memory_header,
	phys: uintptr,
) uint = {
	const max = mem.base + (len(mem.refcounts) * PAGESIZE): uintptr;
	assert(phys >= mem.base && phys < max, "memory_get_refcount: invalid address");
	const ix = ((phys - mem.base) / UPAGESIZE): uint;
	return mem.refcounts[ix];
};

// Looks up the [[memory_header]] which owns a given physical address.
export fn memory_from_phys(phys: uintptr) *memory_header = {
	sync::acquire(&memory_list_lock, "memory_from_phys: memory_list_lock");
	defer sync::release(&memory_list_lock);

	let best: nullable *memory_header = null;
	for (let link = memory_list.head; link != null; link = (link: *types::list).next) {
		const link = link: *types::list;
		const hdr = memory_list_get_header(link);
		const overhead = memory_overhead(len(hdr.refcounts));
		const min = hdr.base + overhead: uintptr * UPAGESIZE;
		const max = hdr.base + len(hdr.refcounts): uintptr * UPAGESIZE;
		const present = phys >= min && phys < max;
		if (!present) {
			continue;
		};

		match (best) {
		case let prev: *memory_header =>
			// If there are fewer pages in hdr than the last best
			// candidate, then hdr is a descendant of "best" (and
			// therefore is the more proximate owner of the physical
			// address in question).
			if (len(hdr.refcounts) < len(prev.refcounts)) {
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
export fn memory_lock(hdr: *memory_header) *locked_memory_header = {
	sync::acquire(&hdr.lock, "memory_lock: hdr.lock");
	return hdr: *locked_memory_header;
};

// Releases the lock on this memory header.
export fn memory_unlock(hdr: *locked_memory_header) void = {
	sync::release(&hdr.lock);
};

export const memory_ctable = caps::ctable {
	move = &caps::move_generic,
	copy = &memory_copy,
	destroy = &memory_destroy,
};

fn memory_copy(dest: *caps::cslot, src: const *caps::capability) (void | errno) = {
	let dest = dest: *memory;
	let src = src: const *memory;
	let header = memory_open(src)!;
	if (header.is_bootstrap) {
		// Bootstrap memory does not have a reference count
		*dest = *src;
		return;
	};

	memory_ref_range(header.base, len(header.refcounts))?;
	*dest = *src;
};

fn memory_destroy(cap: *caps::capability) (void | errno) = {
	let header = memory_open(cap)!;
	if (header.is_bootstrap) {
		// Cannot reclaim bootstrap memory
		return;
	};

	const parent = memory_from_phys(header.base);
	const locked = memory_lock(parent);
	defer memory_unlock(locked);

	const overhead = memory_overhead(len(header.refcounts));
	const refs = memory_get_refcount(locked, header.base);
	if (refs == 1 && header.pages_used != overhead) {
		// Cannot destroy last reference so long as allocations are
		// outstanding
		return EBUSY;
	} else if (refs == 1) {
		memory_unlink(&memory_list, header);
	};

	memory_unref_range(locked, header.base, len(header.refcounts));
};

// Miscellaneous helper functions

// Returns the required overhead, in pages, for a memory capability which
// manages the given number of pages (in total, including the overhead).
fn memory_overhead(pages: size) size = {
	const bitmap_bytes =
		if (pages % 8 == 0) pages / 8
		else pages / 8 + 1;
	const refcount_bytes = pages * size(u8);
	const overhead_bytes = size(memory_header) +
		bitmap_bytes +
		refcount_bytes;
	const overhead_pages =
		if (overhead_bytes % PAGESIZE == 0) overhead_bytes / PAGESIZE
		else overhead_bytes / PAGESIZE + 1;
	return overhead_pages;
};

fn memory_open(cap: *caps::capability) (*memory_header | errno) = {
	if (caps::get_type(cap) != ctype::MEMORY) {
		return EWRONGTYPE;
	};
	const mem = cap: *memory;
	return mmu::phys_tokernel(mem.base): *memory_header;
};

fn memory_list_get_header(link: *types::list) *memory_header = {
	const ptr = link: uintptr;
	return (ptr - offset((null: *memory_header).link)): *memory_header;
};

// Links a [[memory_header]] to a [[types::list]].
fn memory_link(list: *types::list, item: *memory_header) void = {
	let link = &item.link;
	assert(link.prev == null && link.next == null,
		"res::memory_link: attempted to double link memory");

	match (list.head) {
	case let next: *types::list =>
		assert(next.prev == null);
		link.next = next;
		next.prev = link;
		list.head = link;
	case null =>
		list.head = link;
		list.tail = link;
	};
};

// Unlinks a [[memory_header]] from a [[types::list]].
fn memory_unlink(list: *types::list, item: *memory_header) void = {
	let link = &item.link;
	match (link.prev) {
	case let prev: *types::list =>
		prev.next = link.next;
	case null =>
		list.head = link.next;
	};

	match (link.next) {
	case let next: *types::list =>
		next.prev = link.prev;
	case null =>
		list.tail = link.prev;
	};

	link.prev = null;
	link.next = null;
};
