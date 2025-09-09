use arch;
use log;

export type madt_header = struct @packed {
	sdt_header,
	lapic_addr: u32,
	flags: u32,
};

export type madt = struct @packed {
	madt_header,
	records: [*]u8,
};

export type madt_entry_type = enum u8 {
	// Local APIC
	LAPIC,
	// I/O APIC
	IOAPIC,
	// I/O APIC Interrupt Source Override
	IOAPIC_ISO,
	// I/O APIC NMI source
	IOAPIC_NMI_SRC,
	// Local APIC NMI source
	LAPIC_NMI_SRC,
	// Local APIC address override
	LAPIC_ADDR_OVERRIDE,
	// Local x2APIC
	LX2APIC
};

export type madt_entry = struct @packed {
	etype: madt_entry_type,
	length: u8,
};

export type madt_lapic_flag = enum u32 {
	ENABLED = 1 << 0,
	ONLINE_CAPABLE = 1 << 1,
};

export type madt_lapic = struct @packed {
	madt_entry,
	proc_id: u8,
	apic_id: u8,
	flags: madt_lapic_flag,
};

export type madt_ioapic = struct @packed {
	madt_entry,
	id: u8,
	_: u8,
	addr: u32,
	gsib: u32,
};

// Kernel virtual address of LAPIC data.
let lapic: uintptr = 0;

// Initializes the local APIC driver from an MADT header.
export fn init_lapic(madt: *madt) void = {
	lapic = arch::kernel_map_mmio(madt.lapic_addr: uintptr, arch::PAGESIZE);
	log::printfln("Mapped LAPIC at {:x}", lapic);
};
