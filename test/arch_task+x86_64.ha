use uapi;

fn arch_init_context(
	ip: u64,
	sp: u64,
	args: u64...
) uapi::context = {
	let ctx = uapi::context {
		rip = ip,
		rsp = sp,
		...
	};
	const abi = [
		&ctx.rdi,
		&ctx.rsi,
		&ctx.rdx,
		&ctx.rcx,
		&ctx.r8,
		&ctx.r9,
	];
	for (let i = 0z; i < len(args); i += 1) {
		*abi[i] = args[i];
	};
	return ctx;
};
