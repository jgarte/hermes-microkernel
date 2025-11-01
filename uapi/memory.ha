use caps;
use errors::{errno, ENOTSUP};
use log;

export type memory_func = enum u8 {
	ALLOC = 1,

	MAX_FUNC = ALLOC,
};

fn sys_call_memory(
	slot: *caps::cslot,
	user: u32,
	args: valist,
) (u64 | errno) = {
	const func = user: memory_func;
	switch (func) {
	case memory_func::ALLOC =>
		const otype = vaarg(args, caps::ctype);
		const osize = vaarg(args, size);
		log::printfln("sys_call_memory: ctype {}; size {}",
			otype: u32, osize);
		return 0u64;
	case =>
		return ENOTSUP;
	};
};
