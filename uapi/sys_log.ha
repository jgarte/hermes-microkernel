use errors::{errno};
use log;
use strings;

export fn sys_log(msg: uaddr, n: size) (u64, u64) = {
	return sys_return_void(do_sys_log(msg, n));
};

fn do_sys_log(msg: uaddr, n: size) (void | errno) = {
	const data = user_read(msg, n)?;
	const msg = strings::fromutf8_unsafe(data);
	log::print(msg);
};
