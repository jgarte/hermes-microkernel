use caps;
use errors::{errno, ENOTSUP};
use res;
use uapi;
use uapi::{ctype};

fn sys_call_task(
	task: *caps::cslot,
	user: u32,
	ap: valist,
) (u64 | errno) = {
	const func = user: uapi::task_func;
	switch (func) {
	case uapi::task_func::SET_GUARD =>
		// set_guard(guard: u32, bits: u8)
		const guard = vaarg(ap, uint);
		const bits = vaarg(ap, u8);
		res::task_set_guard(task, guard, bits)?;
		return 0u64;
	case =>
		return ENOTSUP;
	};
};
