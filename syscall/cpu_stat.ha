use arch;
use errors::{errno, ENOENT};
use uapi;

export fn cpu_stat(id: u32, buf: uaddr) (u64, u64) = {
	const cpu = arch::getcpu();
	arch::timestamp(cpu, &cpu.stats.kern);
	defer arch::timestamp(cpu, &cpu.stats.user);

	return return_void(do_cpu_stat(id, buf));
};

fn do_cpu_stat(id: u32, buf: uaddr) (void | errno) = {
	let stats = &user_write(buf, size(uapi::cpu_stat))?[0]: *uapi::cpu_stat;
	for (let cpu .. arch::cpus) {
		if (cpu.id == id) {
			stats.user = cpu.stats.user;
			stats.idle = cpu.stats.idle;
			stats.kern = cpu.stats.kern;
			return;
		};
	};
	return ENOENT;
};
