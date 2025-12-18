use rt;
use uapi;
use uapi::{caddr};

// Allocate a free capability address.
export fn capalloc() u32 = {
	const next = rt::bootinfo.unused.start;
	rt::bootinfo.unused.start += 1;
	assert(rt::bootinfo.unused.start < rt::bootinfo.unused.end,
		"Ran out of capabilities");
	return next;
};

// Returns an address for a capability residing in the cspace identified by the
// first parameter.
export fn cspace_relative(cspace: caddr, local: caddr) caddr = {
	return cspace << uapi::INIT_CSPACE_RADIX: caddr | local;
};
