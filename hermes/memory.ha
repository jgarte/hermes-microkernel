use errors::{errno};
use rt;
use uapi;
use uapi::{memory_func, ctype};

// Allocates an object using a memory capability.
export fn memory_alloc(
	mem: uapi::caddr,
	caddr: uapi::caddr,
	otype: ctype,
	osize: size = 0z,
) (uint | errno) = {
	if (osize != 0) {
		return rt::check_u64(rt::sys_call(
			mem | memory_func::ALLOC << 32,
			caddr, otype, osize))?: uint;
	} else {
		return rt::check_u64(rt::sys_call(
			mem | memory_func::ALLOC << 32,
			caddr, otype))?: uint;
	};
};

// Returns the physical memory address of a memory capability.
export fn memory_get_phys(mem: uapi::caddr) (uintptr | errno) = {
	return rt::check_u64(rt::sys_call(
		mem | memory_func::GET_PHYS << 32))?: uintptr;
};

// Returns the number of free pages in a memory capability.
export fn memory_get_free_pages(mem: uapi::caddr) (uint | errno) = {
	return rt::check_u64(rt::sys_call(
		mem | memory_func::GET_FREE_PAGES << 32))?: uint;
};
