use log;
use mmu;

// Interrupt source override map maps IRQs => global system interrupt
let iso_map: [256]u32 = [0...];

def MAX_IOAPIC = 256;
def IOAPIC_IOREGSEL: u32 = 0;
def IOAPIC_IOWIN: u32 = 4;
def IOAPIC_IOAPICID: u8 = 0x00;
def IOAPIC_IOAPICVER: u8 = 0x01;
def IOAPIC_IOAPICARB: u8 = 0x02;
def IOAPIC_IOREDTBL: u8 = 0x10;

export def IOAPIC_REDIR_DEST: u64 = 56;
export def IOAPIC_REDIR_MASK: u64 = 16;

export type ioapic = struct {
	id: u8,
	regs: *[*]u32,
	gsib: u32,
	redirs: u8,
};

let _ioapics: [MAX_IOAPIC]ioapic = [@undefined...];
let ioapics = _ioapics[..0];

@init fn iso_map() void = {
	// Configure default identity map
	for (let i = 0u32; i < len(iso_map); i += 1) {
		iso_map[i] = i;
	};
};

// Returns the GSI associated with a legacy IRQ.
export fn irq_to_gsi(irq: u8) u32 = {
	return iso_map[irq];
};

// Initialize I/O APICs.
export fn init_ioapics(madt: *madt) void = {
	const iter = madt_iter(madt);
	for (const entry => madt_next(&iter)) {
		switch (entry.etype) {
		case madt_entry_type::IOAPIC =>
			const entry = entry: *madt_ioapic;
			init_ioapic(entry);
		case madt_entry_type::IOAPIC_ISO =>
			const entry = entry: *madt_ioapic_iso;
			init_ioapic_iso(entry);
		case =>
			void;
		};
	};
};

// Reads a register from an I/O APIC at the given base address.
export fn ioapic_read(ioapic: *ioapic, reg: u8) u32 = {
	ioapic.regs[IOAPIC_IOREGSEL] = reg;
	return ioapic.regs[IOAPIC_IOWIN];
};

// Writes a register to an I/O APIC at the given base address.
export fn ioapic_write(ioapic: *ioapic, reg: u8, val: u32) void = {
	ioapic.regs[IOAPIC_IOREGSEL] = reg;
	ioapic.regs[IOAPIC_IOWIN] = val;
};

// Reads a redirection entry for the given global system interrupt from the
// applicable I/O APIC.
export fn ioapic_read_redir(gsi: u32) u64 = {
	const ioapic = for (let ioapic &.. ioapics) {
		const min = ioapic.gsib;
		const max = ioapic.gsib + ioapic.redirs;
		if (min <= gsi && gsi < max) {
			break ioapic;
		};
	} else abort("ioapic_read_redir: invalid GSI (no available I/O APIC)");

	const local = (gsi - ioapic.gsib): u8;
	const hi = ioapic_read(ioapic, IOAPIC_IOREDTBL + local * 2);
	const lo = ioapic_read(ioapic, IOAPIC_IOREDTBL + local * 2 + 1);
	return hi << 32u64 | lo;
};

// Writes a redirection entry for the given global system interrupt from the
// applicable I/O APIC.
export fn ioapic_write_redir(gsi: u32, redir: u64) void = {
	const ioapic = for (let ioapic &.. ioapics) {
		const min = ioapic.gsib;
		const max = ioapic.gsib + ioapic.redirs;
		if (min <= gsi && gsi < max) {
			break ioapic;
		};
	} else abort("ioapic_write_redir: invalid GSI (no available I/O APIC)");

	const local = (gsi - ioapic.gsib): u8;
	ioapic_write(ioapic,
		IOAPIC_IOREDTBL + local * 2 + 1,
		(redir >> 32): u32);
	ioapic_write(ioapic,
		IOAPIC_IOREDTBL + local * 2,
		redir: u32);
};

fn init_ioapic(desc: *madt_ioapic) void = {
	if (len(ioapics) > MAX_IOAPIC) {
		log::printfln("Warning: I/O APIC {} disabled", desc.id);
		return;
	};
	let ioapic = ioapic {
		id = desc.id,
		regs = mmu::phys_tokernel(desc.addr: uintptr): *[*]u32,
		gsib = desc.gsib,
		redirs = 0,
	};
	const max_entry = (ioapic_read(&ioapic, IOAPIC_IOAPICVER) >> 16) & 0xFF;
	ioapic.redirs = max_entry: u8 + 1;
	static append(ioapics, ioapic)!;
};

fn init_ioapic_iso(iso: *madt_ioapic_iso) void = {
	iso_map[iso.source] = iso.gsi;
};
