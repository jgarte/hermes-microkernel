use boot;

def USER_PHYS_TOP = 0x800000000000;

fn arch_mmio_init(ctx: *boot::context) void = {
	// TODO: Don't hard-code these addresses
	// APIC area
	mmio_region_reserve(0xFEE00000, 1);
	// I/O APIC area
	mmio_region_reserve(0xFEC00000, 1);
	// MSI region
	mmio_region_reserve(0xFFFFF000, 1);
};
