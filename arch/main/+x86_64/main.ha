use arch;
use boot;
use rt;

// Generic entry point
@symbol("kmain") fn kmain(ctx: *boot::context) never;

// x86_64 entry point
export fn main(ctx: *boot::context) never = {
	// Initialize the PIC first so that we can install interrupts for early
	// console devices
	arch::init_pic();

	// TODO: Set up serial console

	ctx = arch::mmu_init(ctx);

	// Run @init functions
	rt::do_init();

	// x86_64 initialization
	arch::earlyinit();

	// TODO: Configure PIT & timer interrupt

	// Enter generic kernel
	kmain(ctx);
};
