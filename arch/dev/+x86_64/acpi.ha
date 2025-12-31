use boot;
use bytes;
use log;
use mmu;
use strings;

export const RSDP_SIG: [_]u8 = ['R', 'S', 'D', ' ', 'P', 'T', 'R'];
export const MADT_SIG: [_]u8 = ['A', 'P', 'I', 'C'];
export const FADT_SIG: [_]u8 = ['F', 'A', 'C', 'P'];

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

export type fadt = struct @packed {
	sdt_header,
	fw_control: u32,
	dsdt: u32,
	_: u8,
	preferred_pm_profile: u8,
	sci_int: u16,
	sci_cmd: u32,
	acpi_enable: u8,
	acpi_disable: u8,
	s4bios_req: u8,
	pstate_cnt: u8,
	pm1a_evt_blk: u32,
	pm1b_evt_blk: u32,
	pm1a_cnt_blk: u32,
	pm1b_cnt_blk: u32,
	pm2_cnt_blk: u32,
	pm_tmr_blk: u32,
	gpe0_blk: u32,
	gpe1_blk: u32,
	pm1_evt_len: u8,
	pm1_cnt_len: u8,
	pm2_cnt_len: u8,
	pm_tmr_len: u8,
	gpe0_blk_ln: u8,
	gpe1_blk_ln: u8,
	gpe1_base: u8,
	cst_cnt: u8,
	p_lvl2_lat: u16,
	p_lvl3_lat: u16,
	flush_size: u16,
	flush_stride: u16,
	duty_offset: u8,
	duth_width: u8,
	day_alrm: u8,
	mon_alrm: u8,
	century: u8,
	iapc_boot_arch: u16,
	_: u8,
	flags: u32,
	reset_reg: [12]u8,
	reset_value: u8,
	arm_boot_arch: u16,
	fadt_minor_version: u8,
	x_firmware_ctrl: u64,
	x_dsdt: u64,
	x_pm1a_evt_blk: [12]u8,
	x_pm1b_evt_blk: [12]u8,
	x_pm1a_cnt_blk: [12]u8,
	x_pm1b_cnt_blk: [12]u8,
	x_pm2_cnt_blk: [12]u8,
	x_pm_tmr_blk: [12]u8,
	x_gpe0_blk: [12]u8,
	x_gpe1_blk: [12]u8,
	sleep_control_reg: [12]u8,
	sleep_status_reg: [12]u8,
	hypervisor_vendor_ident: u64,
};

// Returns the ACPI version.
export fn acpi_get_version(fadt: *fadt) (u8, u8) = {
	return (fadt.rev, fadt.fadt_minor_version);
};

// Tests if the ACPI version is greater than the minimum required.
export fn acpi_require_version(fadt: *fadt, maj: u8, min: u8) bool = {
	const (have_maj, have_min) = acpi_get_version(fadt);
	if (have_maj < maj) {
		return false;
	} else if (have_maj == maj) {
		return have_min >= min;
	} else {
		return true;
	};
};

// Locates the ACPI [[xsdp]].
export fn acpi_init(ctx: *boot::context) nullable *xsdp = {
	if (ctx.rsdp != 0) {
		if (rsdp_valid(ctx.rsdp)) {
			return mmu::phys_tokernel(ctx.rsdp): *xsdp;
		};
		log::printfln("Warning: bootloader supplied ACPI tables @ {:x} are invalid", ctx.rsdp);
	};

	let ptr = (*(mmu::phys_tokernel(EBDA): *u16): uintptr) << 4;
	// Sanity check this value
	if (ptr < EBDA_MIN) {
		ptr = EBDA_MIN;
	};

	ptr = scan_rsdp(ptr, EBDA_LIM);
	if (ptr != 0) {
		ctx.rsdp = ptr;
		return mmu::phys_tokernel(ptr): *xsdp;
	};

	ptr = scan_rsdp(BIOS_MIN, BIOS_LIM);
	if (ptr != 0) {
		ctx.rsdp = ptr;
		return mmu::phys_tokernel(ptr): *xsdp;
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
	let bytes = mmu::phys_tokernel(addr): *[*]u8;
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
		const xsdt = mmu::phys_tokernel(xsdp.xsdt_addr: uintptr): *xsdt;
		return xsdt_find(xsdt, sig);
	};

	const rsdt = mmu::phys_tokernel(xsdp.rsdt_addr: uintptr): *rsdt;
	const ntab = (rsdt.length - size(sdt_header)) / size(u32);
	for (let i = 0z; i < ntab; i += 1) {
		const tab_addr = rsdt.tables[i]: uintptr;
		const tab = mmu::phys_tokernel(tab_addr): *sdt_header;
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
		const tab = mmu::phys_tokernel(tab_addr): *sdt_header;
		if (bytes::equal(sig, tab.sig)) {
			return tab;
		};
	};
	return null;
};
