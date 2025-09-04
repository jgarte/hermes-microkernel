use arch::main;
use boot;
use log;

export fn kmain(ctx: *boot::context) never = {
	log::println("Hello world!");

	for (true) void;
};
