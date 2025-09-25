use arch;

fn arch_task_init(state: *task_state) void = {
	state.registers = arch::context {
		cs = 0x23,
		ss = 0x1b,
		rflags = (1 << 21) | (1 << 9),
		...
	};
};
