use caps;
use errors::{errno, EINVALID, EINVALCADDR, EBUSY};
use mmu;
use mmu::{PAGESIZE};
use sync;
use types;
use uapi::{ctype};

export type cspace = struct {
	caps::capability,
	radix: u8,
	guardbits: u8,
	guard: u32,
	slots: *opaque,
};

static assert(size(cspace) <= size(caps::cslot));

// Stored at the the end of the list of slots, at the maximum address.
//
// The reserved address is chosen for the convenience of tasks which manage
// cspaces, which can map their own cspace at cslot zero of the task cspace.
//
// This allows the task to address their own capabilities normally, and, given a
// cspace at address N, and a capability at address C within cspace N, resolve C
// like so:
//
// 	N << task.cspace.guardbits + task.cspace.radix | C
type cspace_header = struct {
	caps::capability,
	lock: sync::rwlock,
	// Saves us a translation step when updating refcounts
	phys: uintptr,
};

static assert(size(cspace_header) <= size(caps::cslot));

// Initializes a cspace capability of a given radix, allocating from a provided
// [[memory]] capability.
export fn cspace_init(
	cslot: *caps::cslot,
	mem: *caps::capability,
	radix: u8,
) (*caps::capability | errno) = {
	if (radix < 6 || radix > 32) {
		return EINVALID;
	};

	const npage = cspace_pages_required(radix);
	const phys = memory_alloc(mem, npage)?;
	let slots = mmu::phys_tokernel(phys): *[*]caps::cslot;

	let cslot = cslot: *cspace;
	*cslot = cspace {
		header = ctype::CSPACE,
		radix = radix,
		guardbits = 0,
		guard = 0,
		slots = slots,
	};

	let slots = cspace_slots(cslot);
	for (let slot &.. slots) {
		slot.header = ctype::NULL;
	};

	// Initialize the cspace header
	let (_, header) = cspace_open(cslot)!;
	*header = cspace_header {
		// Set an invalid ctype as a guard against accidentally using
		// this "capability"
		header = 0xFF: ctype,
		lock = sync::RWLOCK_INIT,
		phys = phys,
	};

	return cslot;
};

// Returns the number of physical pages required to store a cspace of the given
// bit depth.
export fn cspace_pages_required(radix: u8) uint = {
	assert(radix <= 32);
	const nslot = 1u << radix;
	return (nslot * size(caps::cslot) / PAGESIZE): uint;
};

// Changes the guard and guard bits for a cspace.
export fn cspace_set_guard(
	cap: *caps::capability,
	guard: u32,
	guardbits: u8,
) (void | errno) = {
	let (cspace, _) = cspace_open(cap)?;
	if (guardbits + cspace.radix > 32) {
		return EINVALID;
	};
	cspace.guard = guard;
	cspace.guardbits = guardbits;
};

// Returns the guard and guard bits for this cspace.
export fn cspace_get_radix(cap: *caps::capability) (u8 | errno) = {
	let (cspace, _) = cspace_open(cap)?;
	return cspace.radix;
};

// Returns the guard and guard bits for this cspace.
export fn cspace_get_guard(cap: *caps::capability) ((u32, u8) | errno) = {
	let (cspace, _) = cspace_open(cap)?;
	return (cspace.guard, cspace.guardbits);
};

// Resolves a capability address to a specific cslot, possibly traversing nested
// cspaces to get to it. The caller must hold the cspace lock if the scheduler
// is running.
export fn cspace_resolve(
	cap: *caps::capability,
	addr: uint,
	max_depth: uint = types::UINT_MAX,
) (*caps::cslot | errno) = {
	let (parent, _) = cspace_open(cap)?;
	let bits = 0u, slot = 0u, depth = 0u;
	for (bits < 32 && depth < max_depth) {
		if (!caps::istype(cap, ctype::CSPACE)) {
			break;
		};

		parent = cap: *cspace;
		const rbits = parent.guardbits + parent.radix;
		defer bits += rbits;
		if (parent.guardbits + bits > 32) {
			return EINVALCADDR;
		};

		const gshift = 32u - (parent.guardbits + bits);
		const gmask = (1u << parent.guardbits) - 1;
		const guard = ((addr >> gshift) & gmask): u32;

		const ashift = 32u - (rbits + bits);
		const amask = (1u << parent.radix) - 1;
		slot = (addr >> ashift) & amask;
		if (guard != parent.guard) {
			return EINVALCADDR;
		};

		const slots = cspace_slots(parent);
		if (slot >= len(slots)) {
			return EINVALCADDR;
		};

		cap = &slots[slot];
		depth += 1;
	};
	return cap: *caps::cslot;
};

// Acquires a read lock on a cspace.
export fn cspace_lock_read(cap: *caps::capability) void = {
	const (_, header) = cspace_open(cap)!;
	sync::acquire_rd(&header.lock, 2);
};

// Releases a read lock on a cspace.
export fn cspace_unlock_read(cap: *caps::capability) void = {
	const (_, header) = cspace_open(cap)!;
	sync::release_rd(&header.lock);
};

// Acquires a write lock on a cspace.
export fn cspace_lock_write(cap: *caps::capability) void = {
	const (_, header) = cspace_open(cap)!;
	sync::acquire_wr(&header.lock, 2);
};

// Releases a write lock on a cspace.
export fn cspace_unlock_write(cap: *caps::capability) void = {
	const (_, header) = cspace_open(cap)!;
	sync::release_wr(&header.lock);
};

// Returns true if two cspaces share the same set of slots.
export fn cspace_equal(a: *caps::capability, b: *caps::capability) bool = {
	const a = a: *cspace;
	const b = b: *cspace;
	assert(caps::istype(a, ctype::CSPACE));
	assert(caps::istype(b, ctype::CSPACE));
	return a.slots == b.slots;
};

// cspace ctable implementation
export const cspace_ctable = caps::ctable {
	copy = &cspace_copy,
	move = &caps::move_generic,
	destroy = &cspace_destroy,
};

fn cspace_copy(dest: *caps::cslot, src: const *caps::capability) (void | errno) = {
	const (src, header) = cspace_open(src)!;
	const npage = cspace_pages_required(src.radix);
	memory_ref_range(header.phys, npage)?;
	return caps::copy_generic(dest, src);
};

fn cspace_destroy(cap: *caps::capability) (void | errno) = {
	const (cspace, header) = cspace_open(cap)!;

	const mem = memory_from_phys(header.phys);
	const locked = memory_lock(mem);
	defer memory_unlock(locked);

	return cspace_destroy_unlocked(locked, cspace);
};

fn cspace_destroy_unlocked(
	locked: *locked_memory_header,
	cap: *caps::capability,
) (void | errno) = {
	const (cspace, header) = cspace_open(cap)!;
	const refcount = memory_get_refcount(locked, header.phys);
	if (refcount == 1) {
		// Cannot release final reference so long as the cspace is not
		// empty. Note: no need to acquire the cspace lock if the
		// reference count is one.
		const slots = cspace_slots(cspace);
		for (let slot &.. slots) {
			if (slot.header != ctype::NULL) {
				return EBUSY;
			};
		};
	};

	const pages = cspace_pages_required(cspace.radix);
	memory_unref_range(locked, header.phys, pages);
};

fn cspace_get_memory(cap: *caps::capability) *memory_header = {
	const (_, header) = cspace_open(cap)!;
	return memory_from_phys(header.phys);
};

// Miscellaneous utilities

fn cspace_open(cap: *caps::capability) ((*cspace, *cspace_header) | errno) = {
	if (!caps::istype(cap, ctype::CSPACE)) {
		return EINVALID;
	};
	const cspace = cap: *cspace;
	const slots = cspace.slots: *[*]caps::cslot;
	const header = &slots[(1u << cspace.radix) - 1]: *cspace_header;
	return (cspace, header);
};

fn cspace_slots(cap: *cspace) []caps::cslot = {
	const slots = cap.slots: *[*]caps::cslot;
	return slots[..(1u << cap.radix) - 1];
};
