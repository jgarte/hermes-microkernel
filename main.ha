use arch::main; // link
use boot;
use caps;
use loader;
use log;
use res;
use mmu;
use sched;

export fn kmain(ctx: *boot::context) never = {
	if (len(ctx.mods) < 1) {
		abort("No boot modules, cannot bootstrap init");
	};

	// TODO: move this cslot into init's cspace
	let memory_cslot = caps::cslot { ... };
	const memory = get_bootstrap_memory(ctx, &memory_cslot);

	const image = mmu::phys_tokernel(ctx.mods[0].phys): *[*]u8;
	const image = image[..ctx.mods[0].length];
	const ld = loader::init(ctx, image, memory)!;
	loader::load(&ld, image)!;

	log::println("Entering userspace");
	res::task_resume(ld.task)!;
	sched::schedule();
};

// Identifies a suitable memory area for bootstrapping and initializes a memory
// capability for it.
fn get_bootstrap_memory(
	ctx: *boot::context,
	cslot: *caps::cslot,
) *caps::capability = {
	let mmax = 0u;
	let bootstrap_mem = -1;
	for (let i = 0; i < len(ctx.mmap): int; i += 1) {
		const area = &ctx.mmap[i];
		if (area.mtype != boot::mtype::CONVENTIONAL) {
			continue;
		};
		if (area.phys == 0 || area.pages <= 1) {
			continue;
		};
		if (area.pages > mmax) {
			bootstrap_mem = i;
			mmax = area.pages;
		};
	};
	assert(bootstrap_mem != -1, "No suitable memory area for bootstrap");
	const area = &ctx.mmap[bootstrap_mem];
	log::printfln("Selected memory area {:x} ({} pages) for bootstrap",
		area.phys, area.pages);
	return res::memory_init_from_phys(cslot, area.phys, area.pages);
};
