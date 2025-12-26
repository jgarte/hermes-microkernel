use atomic;
use arch;
use arch::dev;
use arch::x86_64;
use boot;
use fb;
use log;
use mmu;
use rt;
use sched;

// Bootstrap CPU stack
@symbol("_kernel_stack_top") let _kernel_stack_top: [*]u8;

// Generic entry point
@symbol("kmain") fn kmain(ctx: *boot::context) never;

// x86_64 entry point
export fn main(ctx: *boot::context) never = {
	static let serial = dev::serial_logger { ... };
	dev::serial_init(&serial, dev::COM1);

	// Initialize the MMU as early as possible so we can rely on a sane
	// kernel address space
	ctx = mmu::init(ctx);

	// Initialize VGA later since it relies on MMIO
	static let vga: dev::vga_logger = @undefined;
	dev::vga_init(&vga);

	if (ctx.fb.fb_base != 0) {
		init_bootfb(ctx);
	};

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
		arch::feat |= arch::machflag::ACPI;
		smp_init(ctx, xsdp);
	case null =>
		log::printfln("Warning: ACPI not available");
	};

	// SMP initialization relies on the lower half, so this is deferred
	// until now:
	mmu::unmap_lower_half();

	if (arch::feat & arch::machflag::ACPI != 0) {
		static let apic_irq: arch::irq_handler = @undefined;
		arch::install_irq(&apic_irq, arch::VEC_APIC_TIMER, &on_apic_irq);

		// Wake up APs
		atomic::storeu64(&ap_wait_init, 1);
	} else {
		static let pit_irq: arch::irq_handler = @undefined;
		arch::install_irq(&pit_irq, dev::PIT_IRQ, &on_pit_irq);
		dev::pit_setphase(arch::PREEMPT_HZ);
	};

	// Enter generic kernel
	kmain(ctx);
};

fn on_pit_irq(irq: u8, user: nullable *opaque) void = {
	arch::pic_eoi(dev::PIT_IRQ);
	sched::schedule();
};

fn on_apic_irq(irq: u8, user: nullable *opaque) void = {
	dev::apic_eoi();
	sched::schedule();
};

fn init_bootfb(ctx: *boot::context) void = {
	static let fb: fb::fb_logger = @undefined;
	fb::init_fb_logger(&fb, &ctx.fb);
};
