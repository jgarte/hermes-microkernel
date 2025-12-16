use time;
use uapi;

@symbol("__test_main") fn test_main() void;

export let bootinfo: *uapi::bootinfo = @undefined;

export fn start_ha(bi: *uapi::bootinfo) never = {
	bootinfo = bi;
	time::init_tsc(bi.tsc_rate);

	do_init();
	test_main();
	do_fini();

	for (true) void;
};
