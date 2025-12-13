use caps;
use errors::{errno, ENOTSUP};
use res;
use uapi;

fn sys_call_page(
	page: *caps::cslot,
	user: u32,
	ap: valist,
) (u64 | errno) = {
	const func = user: uapi::page_func;
	switch (func) {
	case uapi::page_func::UNMAP =>
		res::page_unmap(page)?;
		return 0u64;
	case uapi::page_func::GET_PHYS =>
		return res::page_get_phys(page);
	case =>
		return ENOTSUP;
	};
};
