use arch;
use arch::dev;
use boot;
use time;
use uapi;

fn arch_bootinfo_init(ld: *loader, info: *uapi::bootinfo) void = {
	info.tsc_rate = time::get_rate();
	info.rsdp = ld.ctx.rsdp;
	if (ld.ctx.fb.fb_base != 0 && ld.ctx.fb.fb_size != 0) {
		ld.ctx.fb = ld.ctx.fb;
	};
};
