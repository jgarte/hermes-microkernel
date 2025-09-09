use arch;
use arch::dev;
use arch::dev::{madt_entry_type};
use log;

fn smp_init(ahci: *dev::xsdp) void = {
	const madt = match (dev::acpi_find_table(ahci, dev::MADT_SIG)) {
	case let sdt: *dev::sdt_header =>
		yield sdt: *dev::madt;
	case null =>
		log::printfln("SMP disabled; no MADT found");
		return;
	};

	dev::init_lapic(madt);

	let ncpu = 0;
	const reclen = madt.length - size(dev::madt_header);
	const records = madt.records[..reclen];
	for (let i = 0z; i < len(records)) {
		const entry = &records[i]: *dev::madt_entry;
		defer i += entry.length;

		switch (entry.etype) {
		case madt_entry_type::LAPIC =>
			const entry = entry: *dev::madt_lapic;
			log::printfln("SMP: Found processor ID {} => LAPIC {}",
				entry.proc_id, entry.apic_id);
			smp_initcpu(ncpu, entry);
			ncpu += 1;
		case => void;
		};
	};
};

fn smp_initcpu(n: int, lapic: *dev::madt_lapic) void = {
	// Touch up the bootstrap processor
	// XXX: Can the BSP be something other than the 0th processor in ACPI?
	if (n == 0) {
		let cpu = arch::getcpu(n);
		cpu.id = lapic.proc_id;
		cpu.lapic = lapic.apic_id;
		assert(dev::lapic_read(dev::APIC_IDR) == cpu.lapic);
		return;
	};

	// Configure secondary processor
	if (n >= arch::MAX_CPU) {
		log::printfln("Warning: not enabling processor {}:{} (too many CPUs)",
			n, lapic.proc_id);
		return;
	};

	let cpu = arch::getcpu(n);
	cpu.id = lapic.proc_id;
	cpu.lapic = lapic.apic_id;
	// TODO: Allocate a stack

	// TODO: Boot that sucker up
};
