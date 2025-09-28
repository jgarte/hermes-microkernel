use caps;
use res;
use uapi;

// Begins allocating caps for the specified range in the [[uapi::bootinfo]]
// structure via [[cap_alloc]]. Call [[cap_range_end]] once finished.
export fn cap_range_begin(ld: *loader, range: *uapi::cap_range) void = {
	assert(ld.range == null);
	ld.range = range;
	range.start = ld.next_caddr;
	range.end = ld.next_caddr;
};

// Finishes allocating capabilities from the current range. See
// [[cap_range_begin]].
export fn cap_range_end(ld: *loader) void = {
	assert(ld.range != null);
	ld.range = null;
};

// Allocates a capability (returning the address and cslot) from the currently
// selected range via [[cap_range_begin]].
export fn cap_alloc(ld: *loader) (u32, *caps::cslot) = {
	let range = ld.range as *uapi::cap_range;
	let addr = ld.next_caddr;
	range.end = addr;
	ld.next_caddr += 1;
	const slot = res::cspace_resolve(ld.cspace, addr)!;
	return (addr, slot);
};
