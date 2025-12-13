use errors::{errno};
use rt;
use uapi;
use uapi::{page_func};

// Unmaps a page from its vspace.
export fn page_unmap(page: uapi::caddr) (void | errno) = {
	rt::check_void(rt::sys_call(page | page_func::UNMAP << 32))?;
};

// Updates the mappings of a page in a vspace.
export fn page_get_phys(page: uapi::caddr) (void | errno) = {
	rt::check_u64(rt::sys_call(page | page_func::GET_PHYS << 32))?: uintptr;
};
