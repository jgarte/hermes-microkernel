use arch;
use arch::{PAGESIZE};
use caps;
use caps::{ctype};
use errno::{errno, EINVALID};

export type cspace = struct {
	caps::capability,
	radix: u8,
	guardbits: u8,
	guard: uint,
	slots: *[*]caps::cslot,
};

static assert(size(cspace) <= size(caps::cslot));

// Initializes a cspace capability of a given radix, allocating from a provided
// [[memory]] capability.
export fn cspace_init(
	cslot: *caps::cslot,
	mem: *caps::capability,
	radix: uint,
) (*caps::capability | errno) = {
	if (radix > 32) {
		return EINVALID;
	};

	// Sets guardbits to 32 - radix so that, by default, the cspace resolves
	// all bits in any given address. Can be reconfigured by the user later.
	const radix = radix: u8;
	const guardbits = 32 - radix;

	const npage = cspace_pages_required(radix);
	let phys = memory_alloc(mem, npage)?;
	let slots = arch::phys_tokernel(phys): *[*]caps::cslot;

	let cslot = cslot: *cspace;
	*cslot = cspace {
		header = ctype::CSPACE,
		radix = radix,
		guardbits = guardbits,
		guard = 0,
		slots = slots,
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
