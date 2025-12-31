use errors::{errno};
use rt;
use uapi;
use uapi::{mmio_func, ctype};

// Allocates an object using an mmio capability.
export fn mmio_alloc(
	mmio: uapi::caddr,
	caddr: uapi::caddr,
	otype: ctype,
	osize: size = 0z,
) (uint | errno) = {
	if (osize != 0) {
		return rt::check_u64(rt::sys_call(
			mmio | mmio_func::ALLOC << 32,
			caddr, otype, osize))?: uint;
	} else {
		return rt::check_u64(rt::sys_call(
			mmio | mmio_func::ALLOC << 32,
			caddr, otype))?: uint;
	};
};

// Returns the physical memory address of an mmio capability.
export fn mmio_get_phys(mmio: uapi::caddr) (uintptr | errno) = {
	return rt::check_u64(rt::sys_call(
		mmio | mmio_func::GET_PHYS << 32))?: uintptr;
};
