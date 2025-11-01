use rt;

export fn main(bi: *rt::bootinfo) void = {
	let s = "Hello from userspace!\n";
	let d = (*(&s: *[]u8)): *[*]u8;
	let n = len(s);
	rt::sys_log(d, n);
	rt::sys_call(bi.memory.start | 1u64 << 32, 0, 1234);

	for (true) void;
};
