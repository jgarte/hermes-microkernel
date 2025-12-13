use caps;
use errors::{errno, ENOTSUP};
use res;
use uapi::{ctype};

export fn call(user: u64, ...) (u64, u64) = {
	// Note:
	//
	// SYS_call will acquire the lock on the current task's cspace for the
	// duration of its execution.
	const ap = vastart();
	defer vaend(ap);

	const cspace = get_cspace();
	res::cspace_lock_acquire(cspace);
	defer res::cspace_lock_release(cspace);

	const addr = user: u32;
	const user = (user >> 32): u32;
	const slot = match (res::cspace_resolve(cspace, addr)) {
	case let slot: *caps::cslot =>
		yield slot;
	case let err: errno =>
		return return_void(err);
	};

	let result: (u64 | errno) = 0u64;
	switch (caps::get_type(slot)) {
	case ctype::MEMORY =>
		result = sys_call_memory(slot, user, ap);
	case ctype::CSPACE =>
		result = sys_call_cspace(slot, user, ap);
	case ctype::VSPACE =>
		result = sys_call_vspace(slot, user, ap);
	case ctype::TASK =>
		result = sys_call_task(slot, user, ap);
	case ctype::PAGE =>
		result = sys_call_page(slot, user, ap);
	case =>
		result = arch_call(slot, user, ap);
	};

	return return_u64(result);
};
