use arch;
use caps;
use errors::{errno};
use res;
use uapi;

export fn ident(addr: uapi::caddr) (u64, u64) = {
	const cpu = arch::getcpu();
	arch::timestamp(cpu, &cpu.stats.kern);
	defer arch::timestamp(cpu, &cpu.stats.user);

	return return_u64(do_ident(addr));
};

fn do_ident(addr: uapi::caddr) (u64 | errno) = {
	const cspace = get_cspace();
	res::cspace_lock_acquire(cspace);
	defer res::cspace_lock_release(cspace);

	const slot = res::cspace_resolve(cspace, addr)?;
	return caps::get_type(slot): u64;
};
