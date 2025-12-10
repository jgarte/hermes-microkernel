use log;
use rt;

const klog = log::logger {
	write = &klog_write,
	...
};

fn klog_write(sink: *log::logger, data: const []u8) void = {
	rt::sys_log(data: *[*]u8, len(data));
};
