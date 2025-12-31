use caps;
use errors::{errno, EWRONGTYPE, ENOMEM, EBUSY};
use sync;
use types;
use mmu::{PAGESIZE, UPAGESIZE};
use uapi::{ctype};

export type mmio = struct {
	caps::capability,
	has_parent: bool,
	phys: uintptr,
	watermark: uintptr,
	pages: size,
	pages_free: size,
	link: types::list,
};

static assert(size(mmio) <= size(caps::cslot));

let mmio_list = types::list { ... };
let mmio_lock = sync::SPINLOCK_INIT;

// Initializes an [[mmio]] capability for a given physical address.
export fn mmio_init_from_phys(
	cslot: *caps::cslot,
	phys: uintptr,
	pages: size,
	has_parent: bool = false,
) *caps::capability = {
	let cslot = cslot: *mmio;
	*cslot = mmio {
		header = ctype::MMIO,
		has_parent = has_parent,
		phys = phys,
		pages = pages,
		pages_free = pages,
		watermark = 0,
		link = types::list { ... },
	};

	sync::acquire(&mmio_lock);
	mmio_link(&mmio_list, cslot);
	sync::release(&mmio_lock);

	return cslot;
};

// Allocates pages from an MMIO capability.
export fn mmio_alloc(
	cap: *caps::capability,
	pages: size,
) (uintptr | errno) = {
	const mmio = mmio_open(cap)?;
	const remain = mmio.pages - (mmio.watermark / UPAGESIZE): size;
	if (remain < pages) {
		return ENOMEM;
	};
	const phys = mmio.phys + mmio.watermark;
	mmio.watermark += (pages * PAGESIZE): uintptr;
	mmio.pages_free -= pages;
	return phys;
};

// Frees pages from an MMIO region.
export fn mmio_free(cap: *caps::capability, phys: uintptr, pages: size) void = {
	const mmio = mmio_open(cap)!;
	assert(phys >= mmio.phys &&
		phys < (mmio.phys + mmio.pages * PAGESIZE): uintptr);
	assert(mmio.pages_free + pages <= mmio.pages);
	mmio.pages_free -= pages;
	if (mmio.pages_free == 0) {
		mmio.watermark = 0;
	};
};

// Returns the physical memory address for an MMIO capability.
export fn mmio_get_phys(cap: *caps::capability) (uintptr | errno) = {
	return mmio_open(cap)?.phys;
};

// Looks up the [[mmio]] which owns a given physical address.
export fn mmio_from_phys(
	phys: uintptr,
	exclude: nullable *mmio = null,
) *mmio = {
	sync::acquire(&mmio_lock);
	defer sync::release(&mmio_lock);

	let best: nullable *mmio = null;
	for (let link = mmio_list.head; link != null; link = (link: *types::list).next) {
		const link = link: *types::list;
		const cand = mmio_list_get_mmio(link);
		const min = cand.phys;
		const max = cand.phys + cand.pages: uintptr * UPAGESIZE;
		const present = phys >= min && phys < max;
		if (!present) {
			continue;
		};

		match (exclude) {
		case let m: *mmio =>
			if (m == cand) {
				continue;
			};
		case null => void;
		};

		match (best) {
		case let prev: *mmio =>
			// If there are fewer pages in this capability than the
			// last best candidate, then hdr is a descendant of
			// "best" (and therefore is the more proximate owner of
			// the physical address in question).
			if (cand.pages < prev.pages) {
				best = cand;
			};
		case null =>
			best = cand;
		};
	};

	assert(best != null, "mmio_from_phys: unknown physical address");
	return best: *mmio;
};

export const mmio_ctable = caps::ctable {
	destroy = &mmio_destroy,
	move = &mmio_move,
	copy = null, // TODO: Technically possible(?) but a bit annoying
};

fn mmio_destroy(cap: *caps::capability) (void | errno) = {
	let cap = cap: *mmio;
	if (cap.watermark != 0) {
		return EBUSY;
	};
	if (!cap.has_parent) {
		return;
	};
	const parent = mmio_from_phys(cap.phys, cap);
	mmio_free(parent, cap.phys, cap.pages);
};

fn mmio_move(dest: *caps::cslot, src: *caps::cslot) void = {
	let dest_mmio = dest: *mmio;
	let src_mmio = src: *mmio;

	sync::acquire(&mmio_lock);
	defer sync::release(&mmio_lock);

	mmio_unlink(&mmio_list, src_mmio);
	caps::move_generic(dest, src);
	mmio_link(&mmio_list, dest_mmio);
};

fn mmio_open(cap: *caps::capability) (*mmio | errno) = {
	if (!caps::istype(cap, ctype::MMIO)) {
		return EWRONGTYPE;
	};
	return cap: *mmio;
};

fn mmio_list_get_mmio(link: *types::list) *mmio = {
	const ptr = link: uintptr;
	return (ptr - offset((null: *mmio).link)): *mmio;
};

// Links an [[mmio]] capability to a [[types::list]].
fn mmio_link(list: *types::list, item: *mmio) void = {
	let link = &item.link;
	assert(link.prev == null && link.next == null,
		"res::mmio_link: attempted to double link");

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

// Unlinks an [[mmio]] from a [[types::list]].
fn mmio_unlink(list: *types::list, item: *mmio) void = {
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
