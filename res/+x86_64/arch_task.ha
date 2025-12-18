use arch;
use caps;
use errors::{errno, EBUSY};
use sync;
use uapi;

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

// Writes the registers configured for a task.
export fn task_write_registers(
	cap: *caps::capability,
	ctx: const *uapi::context,
) (void | errno) = {
	def MAX_COPY = offset(ctx.intno) / size(u64);

	let task = task_open(cap)?;
	sync::acquire(&task.lock, "task_write_registers: task.lock");
	defer sync::release(&task.lock);
	if (task.flags & task_flag::SUSPENDED == 0) {
		return EBUSY;
	};

	const regs_src = ctx: *[*]u64;
	let regs_dest = &task.ctx: *[*]u64;
	regs_dest[..MAX_COPY] = regs_src[..MAX_COPY];
	task.ctx.rip = ctx.rip;
	task.ctx.rsp = ctx.rsp;
	task.ctx.rflags &= ~RFLAGS_SETTABLE;
	task.ctx.rflags |= ctx.rflags & RFLAGS_SETTABLE;
};

// Reads the registers configured for a task.
export fn task_read_registers(
	cap: *caps::capability,
	ctx: *uapi::context,
) (void | errno) = {
	let task = task_open(cap)?;
	sync::acquire(&task.lock, "task_read_registers: task.lock");
	defer sync::release(&task.lock);
	if (task.flags & task_flag::SUSPENDED == 0) {
		return EBUSY;
	};
	*ctx = task.ctx;
};
