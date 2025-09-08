use arch;
use boot;
use log;
use strings;

const RSDP_SIG: [_]u8 = ['R', 'S', 'D', ' ', 'P', 'T', 'R'];

def EBDA: uintptr = 0x040E;
def EBDA_MIN: uintptr = 0x080000;
def EBDA_LIM: uintptr = 0x0A0000;
def BIOS_MIN: uintptr = 0x0E0000;
def BIOS_LIM: uintptr = 0x100000;

export type rsdp = struct {
	sig: [8]u8,
	chksum: u8,
	oemid: [6]u8,
	rev: u8,
	rdst_addr: u32,
};

export type xsdp = struct {
	rsdp,
	length: u32,
	xsdt_addr: u64,
	exchksum: u8,
	_: [3]u8,
};

// Returns true if the extended fields in an [[xsdp]] are valid (ACPI version
// 2.0 or newer).
export fn xsdp_valid(p: *xsdp) bool = {
	return p.rev == 2;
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
