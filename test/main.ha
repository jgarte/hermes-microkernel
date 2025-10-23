use rt;

export fn main() void = {
	let s = "Hello from userspace!\n";
	let d = (*(&s: *[]u8)): *[*]u8;
	let n = len(s);
	rt::sys_log(d, n);

	for (true) void;
};
