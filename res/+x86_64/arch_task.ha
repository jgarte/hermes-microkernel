use arch;
use caps;
use errno::{errno};

fn arch_task_init(state: *task_state) void = {
	state.registers = arch::context {
		cs = 0x23,
		ss = 0x1b,
		rflags = (1 << 21) | (1 << 9),
		...
	};
};

// Set of rflags userspace is allowed to modify
def RFLAGS_SETTABLE: u64 =
	(1 << 0) |	// Carry
	(1 << 2) |	// Parity
	(1 << 4) |	// Auxillary carry
	(1 << 6) |	// Zero
	(1 << 7) |	// Sign
	(1 << 10) |	// Direction
	(1 << 11);	// Overflow

// Sets the registers configured for a task.
export fn task_set_registers(
	cap: *caps::capability,
	registers: const *arch::context,
) (void | errno) = {
	def MAX_COPY = offset(registers.intno) / size(u64);
	let state = task_open(cap)?.state;
	const regs_src = &registers: *[*]u64;
	let regs_dest = &state.registers: *[*]u64;
	regs_dest[..MAX_COPY] = regs_src[..MAX_COPY];
	state.registers.rip = registers.rip;
	state.registers.rsp = registers.rsp;
	state.registers.rflags &= ~RFLAGS_SETTABLE;
	state.registers.rflags |= registers.rflags & RFLAGS_SETTABLE;
};
