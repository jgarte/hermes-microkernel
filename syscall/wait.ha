use arch;
use errors::{errno};
use uapi;

export fn wait(addr: uapi::caddr, word: u32) (u64, u64) = {
	const cpu = arch::getcpu();
	arch::timestamp(cpu, &cpu.stats.kern);
	defer arch::timestamp(cpu, &cpu.stats.user);

	return return_u64(do_wait(addr));
};

fn do_wait(addr: uapi::caddr) (u64 | errno) = {
	abort(); // TODO
};
