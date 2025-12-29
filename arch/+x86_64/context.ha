use errors::{errno};
use uapi;

export type context = uapi::context;

// Returns true if the given [[context]] originates in the kernel.
export fn is_kernel(ctx: *context) bool = {
	return ctx.cs == 0x08;
};

// entry.s
fn isr_return(rsp: uintptr) never;

// Enters userspace as if returning from an interrupt service routine.
export fn enter_user(ctx: *context, idle: bool = false) never = {
	let cpu = getcpu();
	if (idle) {
		timestamp(cpu, &cpu.stats.idle);
	} else {
		timestamp(cpu, &cpu.stats.user);
	};

	const ctx = ctx: *[*]context;
	cpu.tss.ist[0] = &ctx[1]: uintptr;
	isr_return(&ctx[0]: uintptr);
};

// Sets the syscall return registers for a [[context]] to the result of a
// syscall. This is used to configure the syscall return values when we're not
// going to exit the syscall normally, e.g. when the syscall "returns" via the
// scheduler.
export fn set_abi_result(ctx: *context, ret: (u64 | void | errno)) void = {
	match (ret) {
	case let err: errno =>
		ctx.rax = err;
	case void =>
		ctx.rax = 0;
	case let r: u64 =>
		ctx.rax = 0;
		ctx.rdx = r;
	};
};

// Sets the ABI return registers for a [[context]]. This is used, for example,
// when invoking reply capabilities to populate the return registers of the
// caller.
export fn set_abi_return(ctx: *context, r1: u64, r2: u64) void = {
	ctx.rax = r1;
	ctx.rdx = r2;
};

// Copies the syscall entry details to the current task context. This function
// must be used when the currently executing syscall will not return normally,
// to ensure that the return parameters (IP, SP, etc) are stored on the context.
export fn set_deferred_return() void = {
	const self = getcpu();
	const stack = self.stack: *[*]u64;
	let ctx = get_task(self) as *context;
	ctx.rflags = stack[-1];
	ctx.rip = stack[-2];
	ctx.rbp = stack[-3];
	ctx.rax = stack[-4];
	ctx.rsp = self.ustack;
};

// Returns pointers to the general purpose argument registers, in order, from a
// [[context]].
export fn get_abi_args(ctx: *context) [6]*u64 = {
	return [
		&ctx.rdi,
		&ctx.rsi,
		&ctx.rdx,
		&ctx.rcx,
		&ctx.r8,
		&ctx.r9,
	];
};
