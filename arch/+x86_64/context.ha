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

// Sets the syscall return registers for a [[context]].
export fn set_abi_return(ctx: *context, ret: (u64 | errno)) void = {
	match (ret) {
	case let err: errno =>
		ctx.rax = err;
	case let r: u64 =>
		ctx.rax = 0;
		ctx.rdx = r;
	};

	// Copy a few extra registers from the syscall frame
	const self = getcpu();
	const stack = self.stack: *[*]u64;
	ctx.rflags = stack[-1];
	ctx.rip = stack[-2];
	ctx.rsp = self.ustack;
};
