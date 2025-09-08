use arch;
use arch::dev;
use boot;
use log;
use rt;
use strings;

// Generic entry point
@symbol("kmain") fn kmain(ctx: *boot::context) never;

let serial = dev::serial_logger { ... };

// x86_64 entry point
export fn main(ctx: *boot::context) never = {
	// TODO: Set up VGA logger as well?
	dev::serial_init(&serial, dev::COM1);

	arch::init_pic();

	ctx = arch::mmu_init(ctx);

	// Run @init functions
	rt::do_init();

	// x86_64 initialization
	arch::init();

	match (dev::acpi_init(ctx)) {
	case let xsdp: *dev::xsdp =>
		const oem = strings::fromascii(xsdp.oemid)!;
		log::printfln("ACPI: R/XSDP @ {:x} via {}", xsdp, oem);
	case null =>
		log::printfln("Warning: ACPI not available");
	};

	// TODO: Configure PIT & timer interrupt

	// Enter generic kernel
	kmain(ctx);
};
