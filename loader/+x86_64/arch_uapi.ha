use arch;
use boot;
use uapi;

fn arch_bootinfo_init(ld: *loader, info: *uapi::bootinfo) void = {
	info.tsc_rate = arch::tsc_rate;
	if (ld.ctx.fb.fb_base != 0 && ld.ctx.fb.fb_size != 0) {
		ld.ctx.fb = ld.ctx.fb;
	};
};
