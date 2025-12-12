use errors::{errno};
use rt;
use uapi;
use uapi::{task_func};

// Sets the guard bits on the cspace associated with a task.
export fn task_set_guard(
	task: uapi::caddr,
	guard: u32,
	bits: u8,
) (void | errno) = {
	rt::check_void(rt::sys_call(
		task | task_func::SET_GUARD << 32,
		guard, bits))?;
};
