use arch;
use sched;

export fn schedule() (u64, u64) = {
	let task = arch::getcpu().task as *arch::context;
	arch::set_abi_return(task, 0u64);
	sched::schedule();
};
