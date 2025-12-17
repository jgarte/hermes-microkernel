use arch::x86_64;
use hermes;
use rt;
use strings;
use uapi;

def INIT_BRK = 0x100000000;

def QEMU_VENDOR_STR = 0x40000000;
def PORT_QEMU_SHUTDOWN = 0x501;

let is_qemu = false;
let ioport: uapi::caddr = 0;

fn cpuid_vendor() const str = {
	let cpuid = x86_64::cpuid_out { ... };
	x86_64::cpuid(QEMU_VENDOR_STR, &cpuid);

	static let vendor: [12]u8 = [0...];
	*(&vendor[0]: *u32) = cpuid.ebx;
	*(&vendor[4]: *u32) = cpuid.ecx;
	*(&vendor[8]: *u32) = cpuid.edx;
	return strings::fromutf8_unsafe(vendor);
};

fn arch_test_begin() void = {
	const vendor = cpuid_vendor();
	is_qemu = vendor == "TCGTCGTCGTCG" || vendor == "KVMKVMKVM\0\0\0";

	if (is_qemu) {
		ioport = rt::bootinfo.unused.start;
		rt::bootinfo.unused.start += 1;
		hermes::iocontrol_map(uapi::INIT_CADDR_IOCONTROL,
			ioport, PORT_QEMU_SHUTDOWN, PORT_QEMU_SHUTDOWN)!;
	};
};

fn arch_test_end(nfail: size) void = {
	const out = if (nfail > 0) 1u8 else 0u8;
	if (is_qemu) {
		hermes::ioport_out16(ioport, PORT_QEMU_SHUTDOWN, out)!;
	};
};
