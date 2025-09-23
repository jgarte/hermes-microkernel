use caps;
use res;
use res::{map_flag};

// Radix of init's cspace.
export def INIT_CSPACE_RADIX: uint = 16;

// Size of init's stack (64KiB).
export def INIT_STACK_SIZE: size = 1 << 16;

// Capability address of the init task's cspace.
def INIT_CADDR_CSPACE: uint = 1;

// Capability address of the init task's vspace.
def INIT_CADDR_VSPACE: uint = 2;

// Capability address of the init task itself.
def INIT_CADDR_TASK: uint = 3;

// Address of first dynamically allocated capability.
def INIT_CADDR_DYNAMIC_START: uint = 16;

// Information passed to the init task about the boot environment.
export type bootinfo = struct {
	argv: str,

	// Capability ranges
	bootinfo: cap_range,
	memory: cap_range,
	devmem: cap_range,
	userimage: cap_range,
	stack: cap_range,
	unused: cap_range,

	// Other details
	memory_info: []memory_desc,
	devmem_info: []memory_desc,

	// Arch-specific details
	arch_bootinfo,
};

// Indicates a range of capabilities.
export type cap_range = struct {
	// Inclusive
	start: u32,
	// Exclusive
	end: u32,
};

// A description of a region of memory.
export type memory_desc = struct {
	phys: uintptr,
	pages: uint,
};

fn init_bootinfo(ld: *loader, temp_bi: *bootinfo) *bootinfo = {
	let bootinfo_range = cap_range { ... };
	cap_range_begin(ld, &bootinfo_range);
	defer cap_range_end(ld);

	let (_, page_slot) = cap_alloc(ld);
	const page = res::page_init(page_slot, ld.memory)!;
	res::vspace_map(ld.vspace, INIT_BOOTINFO_ADDR, page, map_flag::W)!;

	let info = INIT_BOOTINFO_ADDR: *bootinfo;
	*info = *temp_bi;
	info.bootinfo = bootinfo_range;
	return info;
};
