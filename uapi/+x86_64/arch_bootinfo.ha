use boot;

// Address to store bootinfo for init.
export def INIT_BOOTINFO_ADDR: uintptr = 0x7fff80000000;

// Initial stack address for init.
export def INIT_STACK_ADDR: uintptr = 0x7fff80000000;

// Capability address of the I/O control capability.
export def INIT_CADDR_IOCONTROL: uint = 8;

// Capability address of the IRQ control capability.
export def INIT_CADDR_IRQCONTROL: uint = 9;

// x86_64-specific boot information
export type arch_bootinfo = struct {
	// Page table capabilities used to load init
	pdpt: cap_range,
	pd: cap_range,
	pt: cap_range,

	// TSC rate in Hz
	tsc_rate: u64,

	// Physical address of ACPI RSDP table
	rsdp: uintptr,

	// Framebuffer provisioned by bootloader, if applicable
	fb: boot::bootfb,
};

// Details about a CPU core installed on the system.
export type cpu_desc = struct {
	id: u32,
};
