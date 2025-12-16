use arch;
use sched;

export fn schedule() never = {
	let task = arch::getcpu().task as *arch::context;
	arch::set_abi_return(task, 0u64);
	sched::schedule();
};
