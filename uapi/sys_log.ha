use log;
use strings;

export fn sys_log(msg: *[*]u8, n: size) void = {
	// TODO: Validate the message address
	const msg = strings::fromutf8_unsafe(msg[..n]);
	log::print(msg);
};
