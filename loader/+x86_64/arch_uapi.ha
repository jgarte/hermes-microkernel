use arch;
use boot;

def INIT_BOOTINFO_ADDR: uintptr = 0x7fff80000000;
def INIT_STACK_ADDR: uintptr = 0x7fff80000000;

// x86_64-specific boot information
export type arch_bootinfo = struct {
	// Page table capabilities used to load init
	pdpt: cap_range,
	pd: cap_range,
	pt: cap_range,

	// TSC rate in Hz
	tsc_rate: u64,

	// Framebuffer provisioned by bootloader, if applicable
	fb: boot::bootfb,
};

fn arch_bootinfo_init(ld: *loader, info: *bootinfo) void = {
	info.tsc_rate = arch::tsc_rate;
	if (ld.ctx.fb.fb_base != 0 && ld.ctx.fb.fb_size != 0) {
		ld.ctx.fb = ld.ctx.fb;
	};
};
