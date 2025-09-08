use arch;
use boot;
use bytes;
use log;
use strings;

export const RSDP_SIG: [_]u8 = ['R', 'S', 'D', ' ', 'P', 'T', 'R'];
export const MADT_SIG: [_]u8 = ['A', 'P', 'I', 'C'];

def EBDA: uintptr = 0x040E;
def EBDA_MIN: uintptr = 0x080000;
def EBDA_LIM: uintptr = 0x0A0000;
def BIOS_MIN: uintptr = 0x0E0000;
def BIOS_LIM: uintptr = 0x100000;

export type rsdp = struct @packed {
	sig: [8]u8,
	chksum: u8,
	oem_id: [6]u8,
	rev: u8,
	rsdt_addr: u32,
};

export type xsdp = struct @packed {
	rsdp,
	length: u32,
	xsdt_addr: u64,
	exchksum: u8,
	_: [3]u8,
};

export type sdt_header = struct @packed {
	sig: [4]u8,
	length: u32,
	rev: u8,
	chksum: u8,
	oem_id: [6]u8,
	oem_tableid: [8]u8,
	oem_rev: u32,
	creator_id: u32,
	creator_rev: u32,
};

export type rsdt = struct @packed {
	sdt_header,
	tables: [*]u32,
};

export type xsdt = struct @packed {
	sdt_header,
	tables: [*]uintptr,
};

// Locates the ACPI [[xsdp]].
export fn acpi_init(ctx: *boot::context) nullable *xsdp = {
	if (ctx.rsdp != 0) {
		if (rsdp_valid(ctx.rsdp)) {
			return arch::phys_tokernel(ctx.rsdp): *xsdp;
		};
		log::printfln("Warning: bootloader supplied ACPI tables @ {:x} are invalid", ctx.rsdp);
	};

	let ptr = (*(arch::phys_tokernel(EBDA): *u16): uintptr) << 4;
	// Sanity check this value
	if (ptr < EBDA_MIN) {
		ptr = EBDA_MIN;
	};

	ptr = scan_rsdp(ptr, EBDA_LIM);
	if (ptr != 0) {
		return arch::phys_tokernel(ptr): *xsdp;
	};

	ptr = scan_rsdp(BIOS_MIN, BIOS_LIM);
	if (ptr != 0) {
		return arch::phys_tokernel(ptr): *xsdp;
	};

	return null;
};

fn scan_rsdp(min: uintptr, max: uintptr) uintptr = {
	for (let ptr = min; ptr < max; ptr += 16) {
		if (rsdp_valid(ptr)) {
			return ptr;
		};
	};
	return 0;
};

fn rsdp_valid(addr: uintptr) bool = {
	let bytes = arch::phys_tokernel(addr): *[*]u8;
	let valid = true;
	for (let i = 0z; i < len(RSDP_SIG); i += 1) {
		if (bytes[i] != RSDP_SIG[i]) {
			valid = false;
			break;
		};
	};
	return valid;
};

// Returns true if the extended fields in an [[xsdp]] are valid (ACPI version
// 2.0 or newer).
export fn xsdp_valid(p: *xsdp) bool = {
	return p.rev != 0;
};

// Attempts to locate an ACPI table with the given signature.
export fn acpi_find_table(xsdp: *xsdp, sig: [4]u8) nullable *sdt_header = {
	if (xsdp_valid(xsdp)) {
		const xsdt = arch::phys_tokernel(xsdp.xsdt_addr: uintptr): *xsdt;
		return xsdt_find(xsdt, sig);
	};

	const rsdt = arch::phys_tokernel(xsdp.rsdt_addr: uintptr): *rsdt;
	const ntab = (rsdt.length - size(sdt_header)) / size(u32);
	for (let i = 0z; i < ntab; i += 1) {
		const tab_addr = rsdt.tables[i]: uintptr;
		const tab = arch::phys_tokernel(tab_addr): *sdt_header;
		if (bytes::equal(sig, tab.sig)) {
			return tab;
		};
	};
	return null;
};

fn xsdt_find(xsdt: *xsdt, sig: [4]u8) nullable *sdt_header = {
	const ntab = (xsdt.length - size(sdt_header)) / size(uintptr);
	for (let i = 0z; i < ntab; i += 1) {
		const tab_addr = xsdt.tables[i];
		const tab = arch::phys_tokernel(tab_addr): *sdt_header;
		if (bytes::equal(sig, tab.sig)) {
			return tab;
		};
	};
	return null;
};
