use errors::{errno, ENOMEM};
use rt;
use uapi;

// TODO: TLS this guy
let recv_jmp = rt::jmp_buf { ... };

// Receives a function call from an endpoint and dispatches it to the
// appropriate handler.
export fn recv(
	ep: uapi::caddr,
	handlers: []*opaque,
	user: nullable *opaque = null,
) (void | errno) = {
	if (rt::setjmp(&recv_jmp) != 0) {
		return;
	};

	const (r, _) = rt::sys_recv(ep,
		handlers: *[*]*opaque, len(handlers),
		user);
	if (r == 0) {
		return;
	} else if (r & (1 << 8) != 0) {
		// Error occured during SYS_recv
		//
		// TODO: Distinguish this somehow in the API?
		return (r & ~(1 << 8)): errno;
	} else {
		// Error occured during SYS_reply
		return r: errno;
	};
};

// Stores a reply capability in the provided capability slot in the caller's
// cspace and returns from [[recv]]. In the event the reply capability cannot be
// stored, returns to the caller of [[defer_reply]] with the error.
export fn defer_reply(addr: uapi::caddr) errno = {
	store_reply(addr)?;
	rt::longjmp(&recv_jmp, 1);
};

// Replies to a reply capability stored with [[defer_reply]].
export fn reply(addr: uapi::caddr, r1: u64, r2: u64) (void | errno) = {
	rt::check_void(rt::sys_reply_to(r1, r2, addr))?;
};

// Returns from [[recv]] without replying to the caller.
export fn skip_reply() void = {
	rt::longjmp(&recv_jmp, 1);
};
