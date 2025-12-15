use arch::x86_64;
use hermes;
use rt;
use strings;
use uapi;

def INIT_BRK = 0x100000000;

def QEMU_VENDOR_STR = 0x40000000;
def QEMU_EDX = 0x47435447;
def QEMU_ECX = 0x43544743;
def QEMU_EBX = 0x54474354;
def PORT_QEMU_SHUTDOWN = 0x501;

let is_qemu = false;
let ioport: uapi::caddr = 0;

fn arch_test_begin() void = {
	let cpuid = x86_64::cpuid_out { ... };
	x86_64::cpuid(QEMU_VENDOR_STR, &cpuid);
	is_qemu =
		cpuid.edx == QEMU_EDX &&
		cpuid.ecx == QEMU_ECX &&
		cpuid.ebx == QEMU_EBX;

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
