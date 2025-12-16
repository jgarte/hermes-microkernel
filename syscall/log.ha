use arch;
use errors::{errno};
use log;
use strings;

export fn log(msg: uaddr, n: size) (u64, u64) = {
	const cpu = arch::getcpu();
	arch::timestamp(cpu, &cpu.stats.kern);
	defer arch::timestamp(cpu, &cpu.stats.user);

	return return_void(do_log(msg, n));
};

fn do_log(msg: uaddr, n: size) (void | errno) = {
	const data = user_read(msg, n)?;
	const msg = strings::fromutf8(data)?;
	log::print(msg);
};
