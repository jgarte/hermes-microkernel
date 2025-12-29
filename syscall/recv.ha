use arch;
use caps;
use errors::{errno};
use res;
use sched;
use uapi;
use uapi::{ctype};

export fn recv(addr: uapi::caddr) (u64, u64) = {
	const cpu = arch::getcpu();
	arch::timestamp(cpu, &cpu.stats.kern);

	const task = arch::get_task(cpu): *res::task_state;
	const cspace = get_cspace();
	res::cspace_lock_read(cspace);
	defer res::cspace_unlock_read(cspace);

	const slot = match (res::cspace_resolve(cspace, addr)) {
	case let slot: *caps::cslot =>
		yield slot;
	case let err: errno =>
		return return_void(err);
	};

	const result = res::endpoint_recv(slot);
	if (!res::task_can_schedule(task)) {
		sched::schedule();
	};
	return return_u64(result);
};
