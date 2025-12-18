use boot;
use caps;
use errors::{errno};
use format::elf;
use res;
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
export fn init(
	ctx: *boot::context,
	image: []u8,
	memory: *caps::capability,
) (loader | errno) = {
	let header = &image[0]: *elf::header64;
	sanity_check(header);

	// Initialize init cspace with a cslot on the stack
	let cspace_slot_init = &caps::cslot { ... };
	let cspace = res::cspace_init(cspace_slot_init,
		memory, uapi::INIT_CSPACE_RADIX)?;

	// Move the cspace into itself and update the reference
	let cspace_slot = res::cspace_resolve(cspace, uapi::INIT_CADDR_CSPACE)?;
	caps::move(cspace_slot, cspace_slot_init)!;
	cspace = cspace_slot;

	// Sets init cspace guard bits to 32 - radix so that, by default, the
	// cspace resolves all bits in any given address. Can be reconfigured by
	// the user later.
	const guardbits = 32 - uapi::INIT_CSPACE_RADIX;
	res::cspace_set_guard(cspace, 0, guardbits)!;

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

	arch_install_caps(&ld);

	// Fill in the vspace with enough page tables to map everything
	//
	// We use a temporary bootinfo to keep track of the page table
	// capabilities, then we replace it with the real bootinfo we'll use for
	// everything else.
	let temp_bootinfo = uapi::bootinfo { ... };
	arch_prepare_vspace(&ld, &temp_bootinfo);
	ld.bootinfo = bootinfo_init(&ld, &temp_bootinfo);

	return ld;
};
