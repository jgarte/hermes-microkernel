use format::elf;
use time;
use uapi;

@symbol("__test_main") fn test_main() void;

export let bootinfo: *uapi::bootinfo = @undefined;

export fn start_ha(iv: *[*]uintptr) never = {
	argc = iv[0]: size;
	argv = &iv[1]: *[*]*u8;
	envp = &argv[argc + 1]: *[*]nullable *u8;

	let i = 0;
	for (envp[i] != null) {
		i += 1;
	};
	auxv = &envp[i+1]: *[*]elf::auxv64;

	for (let i = 0z; auxv[i].a_type != elf::at::NULL; i += 1) {
		const aux = &auxv[i];
		switch (aux.a_type) {
		case elf::at::BOOTINFO =>
			bootinfo = aux.a_ptr: *uapi::bootinfo;
		case => void;
		};
	};

	time::init_tsc(bootinfo.tsc_rate);

	do_init();
	test_main();
	do_fini();

	for (true) void;
};
