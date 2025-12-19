use arch;
use arch::dev;
use arch::dev::{madt_entry_type};
use arch::x86_64;
use atomic;
use boot;
use log;
use mmu;
use sched;
use time;

export fn ap_main() void = {
	let cpu = ap_booting as *arch::cpu;
	arch::bootstrap(cpu);
	arch::init_apic();
	atomic::storeu64(&ap_lock, 1);

	// Spin until the rest of system initialization is done
	for (atomic::loadu64(&ap_wait_init) == 0) void;

	sched::schedule();
};

def AP_STARTUP_ADDR: uintptr = 0x8000;

export let ap_stack_base: uintptr = 0;
@symbol("_ap_bootstrap_start") const ap_bootstrap_start: [*]u8;
@symbol("_ap_bootstrap_end") const ap_bootstrap_end: [*]u8;
@symbol("_ap_bootstrap_pml4") const ap_bootstrap_pml4: [*]u8;

let ap_lock = 0u64;
let ap_wait_init = 0u64;
let ap_booting: nullable *arch::cpu = null;

fn bootstrap_addr(addr: *opaque) *opaque = {
	// Convert addresses relative to the bootstrap payload in the kernel
	// image to addresses relative to AP_STARTUP_ADDR
	const ptr = addr: uintptr;
	return (ptr - &ap_bootstrap_start: uintptr + AP_STARTUP_ADDR): *opaque;
};

// Returns true if the CPU was configured correctly.
fn smp_initcpu(
	fadt: *dev::fadt,
	ctx: *boot::context,
	n: int,
	lapic: *dev::madt_lapic,
) bool = {
	// Configure secondary processor
	if (n >= arch::MAX_CPU) {
		log::printfln("Warning: not enabling processor {}:{} (too many CPUs)",
			n, lapic.proc_id);
		return false;
	};

	const have_online_capable = dev::acpi_require_version(fadt, 6, 3);
	if (lapic.flags & dev::madt_lapic_flag::ENABLED == 0) {
		const online_capable = have_online_capable
			&& lapic.flags & dev::madt_lapic_flag::ONLINE_CAPABLE != 0;
		log::printfln("Warning: CPU {} disabled via ACPI ({:b})",
			lapic.proc_id, lapic.flags: u32);
		return false;
	};

	let cpu = arch::getcpu(n);
	cpu.id = lapic.proc_id;
	cpu.lapic = lapic.apic_id;
	cpu.stack = earlyalloc(ctx, arch::KERNEL_STACK_SIZE)
		+ arch::KERNEL_STACK_SIZE: uintptr;
	ap_stack_base = cpu.stack;

	// Boot up the AP
	let bootstrap_pml4 = bootstrap_addr(&ap_bootstrap_pml4): *u32;
	*bootstrap_pml4 = mmu::kernel_pml4_phys: u32;

	log::printfln("SMP: Booting up AP {}...", cpu.id);
	ap_lock = 0;
	ap_booting = cpu;
	defer ap_booting = null;

	// Send INIT
	dev::lapic_send_ipi(cpu.lapic, 0x4500);
	// Send INIT level de-assert
	dev::lapic_send_ipi(cpu.lapic, 0x8500);
	smp_wait(10);

	for (let i = 0z; i < 2; i += 1) {
		// Clear errors
		dev::lapic_write(dev::APIC_ESR, 0);
		// Send startup IPI
		dev::lapic_send_ipi(cpu.lapic, 0x4600 |
			(AP_STARTUP_ADDR / mmu::PAGESIZE): u32);

		if (smp_wait(100, &ap_lock)) {
			return true;
		};
	};

	log::printfln("AP {} bootup timed out", cpu.id);
	static delete(arch::cpus[n]);
	return false;
};

// Waits up to msec, or cancels if the cancellation word becomes nonzero.
// Returns true if cancelled.
fn smp_wait(msec: u64, cancel: nullable *u64 = null) bool = {
	const base = time::get_ticks();
	const deadline = base + (time::get_rate() / 1000) * msec;
	for (time::get_ticks() < deadline) {
		atomic::membar();
		match (cancel) {
		case let u: *u64 =>
			if (atomic::loadu64(u) == 1) {
				return true;
			};
		case null =>
			void;
		};
	};
	return false;
};

fn smp_init(ctx: *boot::context, ahci: *dev::xsdp) void = {
	const madt = match (dev::acpi_find_table(ahci, dev::MADT_SIG)) {
	case let sdt: *dev::sdt_header =>
		yield sdt: *dev::madt;
	case null =>
		log::println("SMP disabled; no MADT found");
		return;
	};
	const fadt = match (dev::acpi_find_table(ahci, dev::FADT_SIG)) {
	case let sdt: *dev::sdt_header =>
		yield sdt: *dev::fadt;
	case null =>
		log::println("SMP disabled; no FADT found");
		return;
	};

	dev::init_lapic(madt);
	arch::init_apic();

	let bsp = arch::getcpu(0);
	const bsp_lapic_id = dev::lapic_read(dev::APIC_IDR);

	let ap_startup_code = AP_STARTUP_ADDR: *[*]u8;
	const ap_bootstrap_len = (&ap_bootstrap_end: uintptr - &ap_bootstrap_start: uintptr): size;
	ap_startup_code[..ap_bootstrap_len] = ap_bootstrap_start[..ap_bootstrap_len];

	let ncpu = 1;
	const reclen = madt.length - size(dev::madt_header);
	const records = madt.records[..reclen];

	// Initialize BSP
	for (let i = 0z; i < len(records)) {
		const entry = &records[i]: *dev::madt_entry;
		defer i += entry.length;

		if (entry.etype != madt_entry_type::LAPIC) {
			continue;
		};
		const entry = entry: *dev::madt_lapic;
		if (entry.apic_id != bsp_lapic_id) {
			continue;
		};

		bsp.id = entry.proc_id;
		bsp.lapic = entry.apic_id;
		break;
	};

	// Initialize APs
	for (let i = 0z; i < len(records)) {
		const entry = &records[i]: *dev::madt_entry;
		defer i += entry.length;

		if (entry.etype != madt_entry_type::LAPIC) {
			continue;
		};
		const entry = entry: *dev::madt_lapic;
		if (entry.apic_id == bsp_lapic_id) {
			continue;
		};

		if (smp_initcpu(fadt, ctx, ncpu, entry)) {
			ncpu += 1;
		};
	};

	log::printfln("SMP: {} CPUs online", ncpu);
};
