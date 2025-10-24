use arch;
use caps;
use errors::{errno};

fn arch_task_init(state: *task_state) void = {
	state.ctx = arch::context {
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
	ctx: const *arch::context,
) (void | errno) = {
	def MAX_COPY = offset(ctx.intno) / size(u64);
	let state = task_open(cap)?;
	const regs_src = ctx: *[*]u64;
	let regs_dest = &state.ctx: *[*]u64;
	regs_dest[..MAX_COPY] = regs_src[..MAX_COPY];
	state.ctx.rip = ctx.rip;
	state.ctx.rsp = ctx.rsp;
	state.ctx.rflags &= ~RFLAGS_SETTABLE;
	state.ctx.rflags |= ctx.rflags & RFLAGS_SETTABLE;
};
