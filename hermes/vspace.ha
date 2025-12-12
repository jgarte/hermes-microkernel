use errors::{errno};
use rt;
use uapi;
use uapi::{vspace_func, map_flag};

// Maps a virtual memory object (PAGE or page table) into a vspace.
export fn vspace_map(
	vspace: uapi::caddr,
	vaddr: uintptr,
	object: uapi::caddr,
	flags: map_flag = 0,
) (void | errno) = {
	rt::check_void(rt::sys_call(
		vspace | vspace_func::MAP << 32,
		vaddr, object, flags))?;
};

// Updates the mappings of a page in a vspace.
export fn vspace_remap(
	vspace: uapi::caddr,
	object: uapi::caddr,
	flags: map_flag = 0,
) (void | errno) = {
	rt::check_void(rt::sys_call(
		vspace | vspace_func::REMAP << 32,
		object, flags))?;
};
