use arch::main;
use boot;
use caps;
use log;
use res;

export fn kmain(ctx: *boot::context) never = {
	log::println("Hello world!");

	let mslot = caps::cslot { ... };
	let mcap: nullable *caps::capability = null;
	for (let area .. ctx.mmap) {
		if (area.mtype != boot::mtype::CONVENTIONAL) {
			continue;
		};
		mcap = res::memory_initphys(&mslot, area.phys, area.pages);
	};
	const mcap = mcap as *caps::capability;

	for (true) void;
};
