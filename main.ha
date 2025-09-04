use arch::main;
use boot;
use log;

export fn kmain(ctx: *boot::context) never = {
	log::println("Hello world!");

	log::println("Let's cause a page fault: writing 1337 to address 0");
	let x: *int = 0: uintptr: *int;
	*x = 1337;

	for (true) void;
};
