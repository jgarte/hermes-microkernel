use uapi;

@symbol("__test_main") fn test_main() void;

export let bootinfo: *uapi::bootinfo = @undefined;

export fn start_ha(bi: *uapi::bootinfo) never = {
	bootinfo = bi;

	do_init();
	test_main();
	do_fini();

	for (true) void;
};
