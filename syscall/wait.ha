use arch;
use errors::{errno};
use res;
use sched;
use uapi;

export fn wait(addr: uapi::caddr, word: u32) (u64, u64) = {
	const cpu = arch::getcpu();
	arch::timestamp(cpu, &cpu.stats.kern);
	defer arch::timestamp(cpu, &cpu.stats.user);

	return return_u64(do_wait(addr));
};

fn do_wait(addr: uapi::caddr) (u64 | errno) = {
	const cpu = arch::getcpu();
	const task = arch::get_task(cpu): *res::task_state;
	const cspace = get_cspace();
	res::cspace_lock_acquire(cspace);
	defer res::cspace_lock_release(cspace);

	const note = res::cspace_resolve(cspace, addr)?;
	const word = res::notification_wait(note)?;

	if (!res::task_can_schedule(task)) {
		sched::schedule();
	};

	return word: u64;
};
