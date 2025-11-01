// Address to store bootinfo for init.
export def INIT_BOOTINFO_ADDR: uintptr = 0x7fff80000000;

// Initial stack address for init.
export def INIT_STACK_ADDR: uintptr = 0x7fff80000000;

// x86_64-specific boot information
export type arch_bootinfo = struct {
	// Page table capabilities used to load init
	pdpt: cap_range,
	pd: cap_range,
	pt: cap_range,

	// TSC rate in Hz
	tsc_rate: u64,

	// Framebuffer provisioned by bootloader, if applicable
	fb: bootfb,
};

// Framebuffer pixel format.
export type pixel_format = enum uint {
	RGBX8,
	BGRX8,
};

// Framebuffer provided by bootloader. fb_base & fb_size are set to 0 if the
// bootloader did not prepare a framebuffer.
export type bootfb = struct {
	fb_base: uintptr,
	fb_size: size,
	fmt: pixel_format,
	width: u32,
	height: u32,
	stride: u32,
};
