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

	// vbe_mode_info physical address from multiboot (or zero)
	vbe_mode_info: uintptr,
};
