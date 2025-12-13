use uapi;

export type context = uapi::context;

// entry.s
fn isr_return(rsp: uintptr) never;

// Enters userspace as if returning from an interrupt service routine.
export fn enter_user(ctx: *context) never = {
	const ctx = ctx: *[*]context;
	getcpu().tss.ist[0] = &ctx[1]: uintptr;
	isr_return(&ctx[0]: uintptr);
};
