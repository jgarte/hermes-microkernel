// Returns a kernel-addressable slice of bytes of the contents of a page.
export fn page_bytes(phys: uintptr) []u8 = {
	return (phys_tokernel(phys): *[*]u8)[..PAGESIZE];
};
