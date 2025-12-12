use errors::{errno, ENOTSUP};
use caps;
use res;
use uapi::{ctype};

fn arch_memory_alloc(
	mem: *caps::capability,
	cslot: *caps::cslot,
	otype: ctype,
	args: valist,
) (void | errno) = {
	switch (otype) {
	case ctype::PDPT =>
		res::pdpt_init(cslot, mem)?;
	case ctype::PD =>
		res::pd_init(cslot, mem)?;
	case ctype::PT =>
		res::pt_init(cslot, mem)?;
	case =>
		return ENOTSUP;
	};
};
