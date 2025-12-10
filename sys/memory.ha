use caps;
use errors::{errno, ENOTSUP};
use log;
use uapi;

fn sys_call_memory(
	slot: *caps::cslot,
	user: u32,
	args: valist,
) (u64 | errno) = {
	const func = user: uapi::memory_func;
	switch (func) {
	case uapi::memory_func::ALLOC =>
		const otype = vaarg(args, uapi::ctype);
		const osize = vaarg(args, size);
		// TODO: Something useful
		return 0u64;
	case =>
		return ENOTSUP;
	};
};
