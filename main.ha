use arch::main;
use boot;
use caps;
use log;
use res;

export fn kmain(ctx: *boot::context) never = {
	let mslot = caps::cslot { ... };
	let mcap: nullable *caps::capability = null;
	log::println("Memory map:");
	for (let area .. ctx.mmap) {
		log::printfln("{:x} ({} pages): {}",
			area.phys, area.pages,
			boot::mtype_str(area.mtype));
		if (area.mtype != boot::mtype::CONVENTIONAL) {
			continue;
		};
		if (area.pages <= 1) {
			continue;
		};
		mcap = res::memory_initphys(&mslot, area.phys, area.pages);
	};
	const mcap = mcap as *caps::capability;

	for (let i = 0z; i < len(ctx.mods); i += 1) {
		const mod = &ctx.mods[i];
		log::printfln("module {}: {:x} ({} bytes)",
			i, mod.phys, mod.length);
	};

	log::println("Nothing else to do yet...");
	for (true) void;
};
