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
) (u64 | errno) = {
	if (osize != 0) {
		return rt::check_u64(rt::sys_call(
			mem | memory_func::ALLOC << 32,
			caddr, otype, osize));
	} else {
		return rt::check_u64(rt::sys_call(
			mem | memory_func::ALLOC << 32,
			caddr, otype));
	};
};
