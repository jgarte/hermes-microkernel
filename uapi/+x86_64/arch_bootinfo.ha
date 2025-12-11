use boot;

// Address to store bootinfo for init.
export def INIT_BOOTINFO_ADDR: uintptr = 0x7fff80000000;

// Initial stack address for init.
export def INIT_STACK_ADDR: uintptr = 0x7fff80000000;

// Capability address of the I/O control capability.
export def INIT_CADDR_IOCONTROL: uint = 8;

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
