use arch;
use arch::main;
use boot;
use caps;
use loader;
use log;
use res;

export fn kmain(ctx: *boot::context) never = {
	let mslot = caps::cslot { ... };
	let mcap: nullable *caps::capability = null;
	for (let area .. ctx.mmap) {
		if (area.mtype != boot::mtype::CONVENTIONAL) {
			continue;
		};
		if (area.pages <= 1) {
			continue;
		};
		// TODO: Identify a memory area for bootstrapping
		res::memory_init_from_phys(&mslot, area.phys, area.pages)!;
	};

	if (len(ctx.mods) < 1) {
		abort("No boot modules, cannot bootstrap init");
	};
	const image = arch::phys_tokernel(ctx.mods[0].phys): *[*]u8;
	const image = image[..ctx.mods[0].length];
	const ld = loader::init(image);

	log::println("Nothing else to do yet...");
	for (true) void;
};
