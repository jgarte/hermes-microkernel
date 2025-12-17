use arch;
use errors::{errno};
use uapi;

export fn signal(addr: uapi::caddr, word: u32) (u64, u64) = {
	const cpu = arch::getcpu();
	arch::timestamp(cpu, &cpu.stats.kern);
	defer arch::timestamp(cpu, &cpu.stats.user);

	return return_void(do_signal(addr, word));
};

fn do_signal(addr: uapi::caddr, word: u32) (void | errno) = {
	abort(); // TODO
};
