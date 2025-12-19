use errors::{errno};
use uapi;

export type context = uapi::context;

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

// Sets the syscall return registers for a [[context]]. This is used to
// configure the syscall return values when we're not going to exit the syscall
// normally, e.g. when the syscall "returns" via the scheduler.
export fn set_abi_return(ctx: *context, ret: (u64 | errno)) void = {
	match (ret) {
	case let err: errno =>
		ctx.rax = err;
	case let r: u64 =>
		ctx.rax = 0;
		ctx.rdx = r;
	};
};

// Copies the syscall entry details to the current task context. This function
// must be used when the currently executing syscall will not return normally,
// to ensure that the return parameters (IP, SP, etc) are stored on the context.
export fn set_deferred_return(ret: (u64 | errno) = 0u64) void = {
	const self = getcpu();
	const stack = self.stack: *[*]u64;
	let ctx = get_task(self) as *context;
	ctx.rflags = stack[-1];
	ctx.rip = stack[-2];
	ctx.rbp = stack[-3];
	ctx.rsp = self.ustack;
	set_abi_return(ctx, ret);
};
