use errors;
use errors::{errno};
use uapi;

// Checks a syscall outcome which returns an error or void.
export fn check_void(r: (u64, u64)) (void | errno) = {
	const (err, _) = r;
	if (err != 0) {
		return err: errno;
	};
};

// Checks a syscall outcome which returns an error or a u64.
export fn check_u64(r: (u64, u64)) (u64 | errno) = {
	const (err, res) = r;
	if (err != 0) {
		return err: errno;
	};
	return res;
};

export @symbol("rt.do_sys_log") fn sys_log(data: *[*]u8, n: size) void;
export @symbol("rt.do_sys_schedule") fn sys_schedule() void;
@symbol("rt.do_sys_ident") fn do_sys_ident(caddr: uapi::caddr) (u64, u64);
@symbol("rt.do_sys_cpu_stat") fn do_sys_cpu_stat(id: u32, stat: *uapi::cpu_stat) (u64, u64);

export @symbol("rt.do_sys_signal") fn do_sys_signal(caddr: uapi::caddr, word: u32) (u64, u64);
@symbol("rt.do_sys_wait") fn do_sys_wait(caddr: uapi::caddr) (u64, u64);

export @symbol("rt.do_sys_call") fn sys_call(user: u64, ...) (u64, u64);
export @symbol("rt.do_sys_recv") fn sys_recv(
	caddr: uapi::caddr,
	handlers: *opaque,
	nhandler: size,
	user: nullable *opaque,
) (u64, u64);
export @symbol("rt.do_sys_reply") fn sys_reply(
	r1: u64,
	r2: u64,
) (u64, u64);

export @symbol("rt.do_sys_reply_to") fn sys_reply_to(
	r1: u64,
	r2: u64,
	addr: uapi::caddr,
) (u64, u64);

@symbol("rt.do_enosys") fn do_sys_enosys() (u64, u64);

export fn sys_ident(caddr: uapi::caddr) (uapi::ctype | errno) = {
	return check_u64(do_sys_ident(caddr))?: uapi::ctype;
};

export fn sys_cpu_stat(id: u32, stat: *uapi::cpu_stat) (void | errno) = {
	check_void(do_sys_cpu_stat(id, stat))?;
};

export fn sys_signal(caddr: uapi::caddr, word: u32) (void | errno) = {
	check_void(do_sys_signal(caddr, word))?;
};

export fn sys_wait(caddr: uapi::caddr) (u64 | errno) = {
	return check_u64(do_sys_wait(caddr))?;
};

export fn sys_enosys() (void | errno) = {
	check_void(do_sys_enosys())?;
};
