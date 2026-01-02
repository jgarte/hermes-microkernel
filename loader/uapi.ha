use caps;
use format::elf;
use mmu;
use res;
use strings;
use types::c;
use uapi;
use uapi::{map_flag};

type environ = struct {
	argc: size,
	argv: [2]nullable *c::char,
	envp: [1]nullable *c::char,
	auxv: [2]elf::auxv64,
	bootinfo: uapi::bootinfo,
};

// Allocates, maps, and partially initializes the bootinfo structure.
fn bootinfo_init(ld: *loader, temp_bi: *uapi::bootinfo) void = {
	let bootinfo_range = uapi::cap_range { ... };
	cap_range_begin(ld, &bootinfo_range);
	defer cap_range_end(ld);

	let (_, page_slot) = cap_alloc(ld);
	const page = res::page_init(page_slot, ld.memory)!;
	res::vspace_map(ld.vspace, uapi::INIT_STACK_ADDR, page, map_flag::W)!;

	let env = uapi::INIT_STACK_ADDR: *environ;
	let info = &env.bootinfo;
	*info = *temp_bi;
	info.bootinfo = bootinfo_range;
	arch_bootinfo_init(ld, info);
	ld.bootinfo = info;

	env.argc = 1;

	const arglen = len(ld.ctx.cmdline);
	let argv = bootinfo_alloc(ld, arglen + 1): *[*]u8;
	argv[..arglen] = strings::toutf8(ld.ctx.cmdline);
	argv[arglen] = 0;
	env.argv[0] = argv: *c::char;
	env.argv[1] = null;

	env.envp[0] = null;

	env.auxv[0] = elf::auxv64 {
		a_type = elf::at::BOOTINFO,
		a_ptr = info,
	};
	env.auxv[1] = elf::auxv64 {
		a_type = elf::at::NULL,
	};
};

// Reserves space in the bootinfo page, e.g. for the argument vector.
export fn bootinfo_alloc(ld: *loader, bytes: size) []u8 = {
	// TODO: Allow bootinfo size to exceed one page
	assert(ld.bootinfo_size + bytes <= mmu::PAGESIZE);
	const base = ld.bootinfo: *[*]u8;
	const start = ld.bootinfo_size;
	const end = ld.bootinfo_size + bytes;
	defer ld.bootinfo_size += bytes;
	return base[start..end];
};
