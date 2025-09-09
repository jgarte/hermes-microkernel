use arch;
use arch::dev;
use boot;
use log;
use rt;

// Bootstrap CPU stack
let @symbol("_kernel_stack_top") _kernel_stack_top: [*]u8;

// Generic entry point
@symbol("kmain") fn kmain(ctx: *boot::context) never;

// x86_64 entry point
export fn main(ctx: *boot::context) never = {
	static let serial = dev::serial_logger { ... };
	dev::serial_init(&serial, dev::COM1);

	// TODO: Set up VGA logger as well?

	arch::init_pic();

	ctx = arch::mmu_init(ctx);

	// Run @init functions
	rt::do_init();

	// x86_64 initialization
	let self = arch::getcpu(0);
	self.stack = &_kernel_stack_top: uintptr;
	arch::bootstrap(self);

	// SMP initialization, if appropriate
	match (dev::acpi_init(ctx)) {
	case let xsdp: *dev::xsdp =>
		smp_init(xsdp);
	case null =>
		log::printfln("Warning: ACPI not available");
	};

	// TODO: Configure PIT & timer interrupt

	// Enter generic kernel
	kmain(ctx);
};
