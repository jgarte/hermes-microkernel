use errors::{errno, ENOTSUP};
use caps;
use uapi::{ctype};

fn arch_memory_alloc(
	mem: *caps::capability,
	cslot: *caps::cslot,
	otype: ctype,
	args: valist,
) (u64 | errno) = {
	switch (otype) {
	case ctype::PDPT =>
		abort(); // TODO
	case ctype::PD =>
		abort(); // TODO
	case ctype::PT =>
		abort(); // TODO
	case =>
		return ENOTSUP;
	};
};
