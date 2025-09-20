use arch;
use arch::dev;
use boot;
use log;
use mmu;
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

	// Initialize the MMU as early as possible so we can rely on a sane
	// kernel address space
	ctx = mmu::init(ctx);

	// Run @init functions
	//
	// These can rely on the memory map being sane but not on anything else
	// being initialized.
	rt::do_init();

	// Bootstrap CPU initialization
	let self = arch::getcpu(0);
	self.stack = &_kernel_stack_top: uintptr;
	arch::bootstrap(self);

	// SMP initialization, if appropriate
	match (dev::acpi_init(ctx)) {
	case let xsdp: *dev::xsdp =>
		smp_init(ctx, xsdp);
	case null =>
		log::printfln("Warning: ACPI not available");
	};

	// SMP initialization relies on the lower half, so this is deferred
	// until now:
	mmu::unmap_lower_half();

	// TODO: Configure PIT & timer interrupt

	// Enter generic kernel
	kmain(ctx);
};
