use mmu;
use time;

export type madt_header = struct @packed {
	sdt_header,
	lapic_addr: u32,
	flags: u32,
};

export type madt = struct @packed {
	madt_header,
	records: [*]u8,
};

export type madt_iterator = struct {
	records: []u8,
	i: size,
};

// Iterates through records in an [[madt]]. See [[madt_next]].
export fn madt_iter(madt: *madt) madt_iterator = {
	const reclen = madt.length - size(madt_header);
	const records = madt.records[..reclen];
	return madt_iterator {
		records = records,
		i = 0z,
	};
};

// Returns the next entry from an [[madt]].
export fn madt_next(iter: *madt_iterator) (*madt_entry | done) = {
	if (iter.i >= len(iter.records)) {
		return done;
	};
	const entry = &iter.records[iter.i]: *madt_entry;
	defer iter.i += entry.length;
	return entry;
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

export type madt_ioapic_iso = struct @packed {
	madt_entry,
	bus: u8,
	source: u8,
	gsi: u32,
	flags: u16,
};

// Kernel virtual address of LAPIC data.
let lapic: *[*]u32 = @undefined;

// Initializes the local APIC driver from an MADT header.
export fn init_lapic(madt: *madt) void = {
	lapic = mmu::kernel_mmap(
		madt.lapic_addr: uintptr,
		mmu::PAGESIZE,
		true): *[*]u32;
};

// Reads a register from the LAPIC.
export fn lapic_read(reg: u32) u32 = {
	assert(lapic != null, "lapic_read: LAPIC not initialized");
	return lapic[reg / size(u32)];
};

// Writes a register to the LAPIC.
export fn lapic_write(reg: u32, val: u32) void = {
	assert(lapic != null, "lapic_write: LAPIC not initialized");
	lapic[reg / size(u32)] = val;
};

// Sends an inter-process interrupt to another CPU.
export fn lapic_send_ipi(targ_lapic_id: u32, val: u32) void = {
	lapic_write(APIC_ICR_HI, targ_lapic_id << 24);
	lapic_write(APIC_ICR_LO, val);
	for (lapic_read(APIC_ICR_LO) & 1 << 12 != 0) void;
};

let timer_rate = 0u32;

// Configures the APIC timer to periodically interrupt.
export fn apic_configure_timer(rate: u64) void = {
	lapic_write(APIC_TDCR, 3);		// Set divider to 16
	lapic_write(APIC_TICR, 0xFFFFFFFF);	// Set initial count

	// Time the APIC with the TSC
	const start = time::get_ticks();
	const deadline = start + time::get_rate() / rate;
	for (time::get_ticks() < deadline) void;
	lapic_write(APIC_TimerLVTE, APIC_LVT_TIMER_MASK);

	timer_rate = 0xFFFFFFFF - lapic_read(APIC_TCCR);
};

// Configures the APIC timer to periodically interrupt.
export fn apic_enable_timer(irq: u8) void = {
	lapic_write(APIC_TimerLVTE, irq | APIC_LVT_TIMER_PERIODIC);
	lapic_write(APIC_TDCR, 3);
	lapic_write(APIC_TICR, timer_rate);
};

// Configures the APIC timer to periodically interrupt.
export fn apic_disable_timer() void = {
	lapic_write(APIC_TimerLVTE, APIC_LVT_TIMER_MASK);
};

// Signals end-of-interrupt to the local APIC.
export fn apic_eoi() void = {
	lapic_write(APIC_EOI, 0);
};
