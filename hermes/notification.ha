use errors::{errno};
use rt;
use uapi;
use log;

// Signals a notification capability.
export fn signal(addr: uapi::caddr, note: u32 = 1) (void | errno) = {
	return rt::check_void(rt::do_sys_signal(addr, note))?;
};

// Waits on a notification capability.
export fn wait(addr: uapi::caddr) (u64 | errno) = {
	return rt::sys_wait(addr);
};
