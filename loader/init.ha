use boot;
use bytes;
use caps;
use errno::{errno};
use format::elf;
use log;
use res;
use res::{map_flag};
use strings;
use mmu;
use uapi;

export type loader = struct {
	ctx: *boot::context,
	header: *elf::header64,
	memory: *caps::capability,
	cspace: *caps::capability,
	vspace: *caps::capability,
	task: *caps::capability,
	bootinfo: *uapi::bootinfo,

	// For dynamically allocating capabilities
	range: nullable *uapi::cap_range,
	next_caddr: u32,
	bootinfo_size: size,
};

// Loads init's program image and initializes its capabilities and other data
// structures. Returns the task capability for init.
export fn load(
	ctx: *boot::context,
	image: []u8,
	memory: *caps::capability,
) (*caps::capability | errno) = {
	let header = &image[0]: *elf::header64;
	sanity_check(header);
	log::printfln("Load init with command line: {}", ctx.cmdline);

	// Initialize init cspace with a cslot on the stack
	let cspace_slot_init = &caps::cslot { ... };
	let cspace = res::cspace_init(cspace_slot_init,
		memory, uapi::INIT_CSPACE_RADIX)?;

	// Move the cspace into itself and update the reference
	let cspace_slot = res::cspace_resolve(cspace, uapi::INIT_CADDR_CSPACE)?;
	caps::move(cspace_slot, cspace_slot_init)!;
	cspace = cspace_slot;

	// Proceed now that the circle is squared
	let vspace_slot = res::cspace_resolve(cspace, uapi::INIT_CADDR_VSPACE)?;
	const vspace = res::vspace_init(vspace_slot, memory)?;
	res::vspace_activate(vspace)?;

	let task_slot = res::cspace_resolve(cspace, uapi::INIT_CADDR_TASK)?;
	const task = res::task_init(task_slot, memory)?;

	let ld = loader {
		ctx = ctx,
		header = header,
		memory = memory,
		cspace = cspace,
		vspace = vspace,
		task = task,
		range = null,
		next_caddr = uapi::INIT_CADDR_DYNAMIC_START,
		bootinfo = null: *uapi::bootinfo,
		bootinfo_size = size(uapi::bootinfo),
	};

	// Fill in the vspace with enough page tables to map everything
	//
	// We use a temporary bootinfo to keep track of the page table
	// capabilities, then we replace it with the real bootinfo we'll use for
	// everything else.
	let temp_bootinfo = uapi::bootinfo { ... };
	arch_prepare_vspace(&ld, &temp_bootinfo);
	ld.bootinfo = bootinfo_init(&ld, &temp_bootinfo);

	// Load the executable, stack, etc
	let argv = bootinfo_alloc(&ld, len(ld.ctx.cmdline));
	argv[..] = strings::toutf8(ld.ctx.cmdline);
	load_uimage(&ld)?;
	prepare_stack(&ld)?;

	return ld.task;
};

fn prepare_stack(ld: *loader) (void | errno) = {
	cap_range_begin(ld, &ld.bootinfo.stack);
	defer cap_range_end(ld);

	let vaddr = uapi::INIT_STACK_ADDR - mmu::UPAGESIZE;
	for (let i = 0z; i < uapi::INIT_STACK_SIZE / mmu::PAGESIZE; i += 1) {
		const (_, cslot) = cap_alloc(ld);
		const page = res::page_init(cslot, ld.memory)?;
		res::vspace_map(ld.vspace, vaddr, page, map_flag::W)?;
		vaddr -= mmu::UPAGESIZE;
	};
};

fn sanity_check(header: *elf::header64) void = {
	if (!bytes::equal(header.e_ident[..len(elf::MAGIC)], elf::MAGIC)) {
		abort("loader: invalid ELF file (bad magic)");
	};
	if (header.e_type != elf::elf_type::EXEC) {
		abort("loader: not an executable");
	};
	if (header.e_machine != elf::TARGET_MACHINE) {
		abort("loader: binary for wrong target");
	};
};
