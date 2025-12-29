use arch;
use sched;

export fn schedule() never = {
	const cpu = arch::getcpu();
	arch::timestamp(cpu, &cpu.stats.kern);

	let task = arch::getcpu().task as *arch::context;
	arch::set_deferred_return();
	arch::set_abi_result(task, 0u64);
	sched::schedule();
};
