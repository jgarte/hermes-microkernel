use caps;
use errors::{errno};
use res;

export fn sys_ident(addr: caddr) (u64, u64) = {
	return sys_return_u64(do_sys_ident(addr));
};

fn do_sys_ident(addr: caddr) (u64 | errno) = {
	const cspace = get_cspace();
	res::cspace_lock_acquire(cspace);
	defer res::cspace_lock_release(cspace);

	const slot = res::cspace_resolve(cspace, addr)?;
	return caps::get_type(slot): u64;
};
