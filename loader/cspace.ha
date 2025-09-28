use caps;
use res;
use uapi;

fn cap_range_begin(ld: *loader, range: *uapi::cap_range) void = {
	assert(ld.range == null);
	ld.range = range;
	range.start = ld.next_caddr;
	range.end = ld.next_caddr;
};

fn cap_range_end(ld: *loader) void = {
	assert(ld.range != null);
	ld.range = null;
};

fn cap_alloc(ld: *loader) (u32, *caps::cslot) = {
	let range = ld.range as *uapi::cap_range;
	let addr = ld.next_caddr;
	range.end = addr;
	ld.next_caddr += 1;
	const slot = res::cspace_resolve(ld.cspace, addr)!;
	return (addr, slot);
};
