use rt;

// Allocate a free capability address.
export fn capalloc() u32 = {
	const next = rt::bootinfo.unused.start;
	rt::bootinfo.unused.start += 1;
	return next;
};
