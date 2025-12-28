use arch;
use caps;
use errors::{errno, EWRONGTYPE};
use mmu;
use rt;
use sync;
use types;
use uapi::{ctype};

export type endpoint = struct {
	caps::capability,
	state: *ep_state,
};

static assert(size(endpoint) <= size(caps::cslot));

export type ep_state = struct {
	callq: blockq,
	recvq: blockq,
};

// Initializes a new endpoint capability.
export fn endpoint_init(
	cslot: *caps::cslot,
	mem: *caps::capability,
) (*caps::capability | errno) = {
	let state = memory_alloc(mem, 1)?;
	let state = mmu::phys_tokernel(state): *ep_state;
	state.callq.lock = sync::SPINLOCK_INIT;
	state.recvq.lock = sync::SPINLOCK_INIT;

	let cslot = cslot: *endpoint;
	*cslot = endpoint {
		header = ctype::ENDPOINT,
		state = state,
	};
	return cslot;
};

// Calls an endpoint.
export fn endpoint_call(
	cap: *caps::capability,
	user: u64,
	ap: valist,
) (u64 | errno) = {
	let (ep, state) = endpoint_open(cap)?;

	sync::acquire(&state.recvq.lock);

	if (state.recvq.head == null) {
		sync::release(&state.recvq.lock);
		endpoint_call_blocking(ep, state, user, ap);
		return 0u64;
	};

	defer sync::release(&state.recvq.lock);
	const recv = blockq_get_task(state.recvq.head: *types::list);
	abort(); // TODO
};

fn endpoint_call_blocking(
	ep: *endpoint,
	state: *ep_state,
	user: u64,
	ap: valist,
) void = {
	sync::acquire(&state.callq.lock);
	defer sync::release(&state.callq.lock);

	let self = arch::getcpu().task: *task_state;
	task_block(&state.callq, self);

	const ap = &ap: *rt::va_list;
	const gps = rt::va_list_gps(ap);

	let i = 0z;
	let save = arch::get_abi_args(self);
	*save[0] = user;
	for (let arg .. save[1..]) {
		*arg = gps[i];
		i += 1;
	};
};

// Receives a call on an endpoint.
export fn endpoint_recv(cap: *caps::capability) (u64 | errno) = {
	let (ep, state) = endpoint_open(cap)?;

	sync::acquire(&state.callq.lock);

	if (state.callq.head == null) {
		sync::release(&state.callq.lock);
		endpoint_recv_blocking(ep, state);
		return 0u64;
	};

	defer sync::release(&state.callq.lock);
	let call = blockq_get_task(state.callq.head: *types::list);
	let self = arch::getcpu().task: *task_state;

	arch::set_deferred_return(0u64);

	let recv_args = arch::get_abi_args(self);
	let call_args = arch::get_abi_args(call);
	// TODO: Store unwrapped badge here
	*recv_args[0] = *call_args[0] << 32;

	for (let i = 1z; i < len(recv_args); i += 1) {
		*recv_args[i] = *call_args[i];
	};

	// Remove caller from block queue and configure a reply capability
	reply_init(&self.reply, call);
	blockq_unlink(&state.callq, call);

	// Unlock receiver's cspace, since we bypass the normal syscall return
	// via SYS_recv
	cspace_unlock_read(&self.cspace);

	// Return directly to userspace, restoring ABI registers
	// TODO: A speedier ABI-oriented return might be possible
	arch::enter_user(&self.ctx);
};

fn endpoint_recv_blocking(ep: *endpoint, state: *ep_state) void = {
	sync::acquire(&state.recvq.lock);
	defer sync::release(&state.recvq.lock);

	let self = arch::getcpu().task: *task_state;
	task_block(&state.callq, self);
};

fn endpoint_open(cap: *caps::capability) ((*endpoint, *ep_state) | errno) = {
	if (!caps::istype(cap, ctype::ENDPOINT)) {
		return EWRONGTYPE;
	};
	const ep = cap: *endpoint;
	return (ep, ep.state);
};
