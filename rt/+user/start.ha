use time;
use uapi;

export let bootinfo: *uapi::bootinfo = @undefined;

export fn start(bi: *uapi::bootinfo) never = {
	bootinfo = bi;
	time::init_tsc(bi.tsc_rate);

	for (true) void;
};
