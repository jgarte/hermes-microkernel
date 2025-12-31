use arch;
use caps;
use errors::{errno, ENOTSUP};
use res;
use sched;
use uapi::{ctype};

export fn call(user: u64, ...) (u64, u64) = {
	const cpu = arch::getcpu();
	arch::timestamp(cpu, &cpu.stats.kern);

	const ap = vastart();
	defer vaend(ap);

	// Note: SYS_call retains a lock on the caller's cspace for its duration
	const task = arch::get_task(cpu): *res::task_state;
	const cspace = get_cspace();
	res::cspace_lock_read(cspace);
	defer res::cspace_unlock_read(cspace);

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
	case ctype::MMIO =>
		result = sys_call_mmio(slot, user, ap);
	case ctype::CSPACE =>
		result = sys_call_cspace(slot, user, ap);
	case ctype::VSPACE =>
		result = sys_call_vspace(slot, user, ap);
	case ctype::TASK =>
		result = sys_call_task(slot, user, ap);
	case ctype::PAGE =>
		result = sys_call_page(slot, user, ap);
	case ctype::ENDPOINT =>
		result = res::endpoint_call(slot, user, ap);
	case =>
		result = arch_call(slot, user, ap);
	};

	// We defer rescheduling until now in order to release any outstanding
	// locks (such as the cspace lock held by this function).
	if (!res::task_can_schedule(task)) {
		sched::schedule();
	};

	arch::timestamp(cpu, &cpu.stats.user);
	return return_u64(result);
};
