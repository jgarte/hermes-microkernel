use errors::{errno};
use rt;
use uapi;

export fn recv(ep: uapi::caddr, handlers: []*opaque) (void | errno) = {
	const (r, _) = rt::sys_recv(ep, handlers: *[*]*opaque, len(handlers));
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
