use arch;
use caps;
use errors::{errno, EWRONGTYPE, EDESTROYED};
use mmu;
use rt;
use sched;
use sync;
use types;
use uapi;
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
	let call = arch::getcpu().task: *task_state;

	const ap = &ap: *rt::va_list;
	const gps = rt::va_list_gps(ap);

	let i = 0z;
	let save = arch::get_abi_args(call);
	*save[0] = user << 32;
	for (let arg .. save[1..]) {
		*arg = gps[i];
		i += 1;
	};

	return endpoint_do_call(ep, state, call);
};

// Calls an endpoint from a faulted task.
export fn endpoint_fault(cap: *caps::capability) (u64 | errno) = {
	let (ep, state) = endpoint_open(cap)?;
	let call = arch::getcpu().task: *task_state;
	// Faults should not save the ABI registers from the caller (since we
	// didn't get here from a syscall, but from an ISR). Skip most of the
	// call setup.
	return endpoint_do_call(ep, state, call);
};

fn endpoint_do_call(
	ep: *endpoint,
	state: *ep_state,
	call: *task_state,
) (u64 | errno) = {
	// Acquires the recvq lock to look for a pending receiver, and the callq
	// lock to insert ourselves into the callq in case there is no receiver.
	//
	// We need to hold both in order to prevent races with endpoint_recv,
	// which does a similar process in reverse.
	sync::acquire(&state.callq.lock);
	sync::acquire(&state.recvq.lock);
	defer {
		sync::release(&state.recvq.lock);
		sync::release(&state.callq.lock);
	};

	if (state.recvq.head == null) {
		task_block(&state.callq, call);
		return 0u64;
	};

	// Unlock the syscall context's cspace lock, since we don't return
	// normally through SYS_call.
	cspace_unlock_read(&call.cspace);

	if (call.flags & task_flag::FAULTED == 0) {
		arch::set_deferred_return();
		arch::set_abi_result(call, void);
	};

	const recv = blockq_get_task(state.recvq.head: *types::list);
	endpoint_do_recv(ep, state, call, recv);
	// TODO: Ideally we would return directly to the receiver
	sched::schedule();
};

// Receives a call on an endpoint.
export fn endpoint_recv(cap: *caps::capability) (u64 | errno) = {
	let (ep, state) = endpoint_open(cap)?;
	let recv = arch::getcpu().task: *task_state;

	sync::acquire(&state.callq.lock);
	sync::acquire(&state.recvq.lock);
	defer {
		sync::release(&state.recvq.lock);
		sync::release(&state.callq.lock);
	};

	if (state.callq.head == null) {
		task_block(&state.recvq, recv);
		return 0u64;
	};

	let call = blockq_get_task(state.callq.head: *types::list);

	arch::set_deferred_return();

	// Unlock the syscall context's cspace lock, since we don't return
	// normally through SYS_recv.
	cspace_unlock_read(&recv.cspace);

	endpoint_do_recv(ep, state, call, recv);
	// TODO: Ideally we would return directly to the receiver
	sched::schedule();
};

// Performs the final recv operation.
fn endpoint_do_recv(
	ep: *endpoint,
	state: *ep_state,
	call: *task_state,
	recv: *task_state,
) void = {
	let recv_args = arch::get_abi_args(recv);

	const is_fault = call.flags & task_flag::FAULTED != 0;
	if (is_fault) {
		*recv_args[0] = call.fault_kind: u64 << 32;
		for (let i = 0z; i < len(call.fault_info); i += 1) {
			*recv_args[i + 1] = call.fault_info[i];
		};
	} else {
		let call_args = arch::get_abi_args(call);
		// TODO: Bulk transfers, capability transfers, badges, etc
		for (let i = 0z; i < len(recv_args); i += 1) {
			*recv_args[i] = *call_args[i];
		};
	};

	arch::set_abi_result(recv, void);

	// Caller should be blocked, but not on the call queue. It can be
	// unblocked via the reply capability.
	if (blockq_linked(call)) {
		blockq_unlink(&state.callq, call);
	} else {
		const state = task_begin_state_change(call);
		defer task_end_state_change(call, state);
		call.flags |= task_flag::BLOCKED;
	};

	// Unblock receiver, if necessary.
	if (blockq_linked(recv)) {
		task_unblock(&state.recvq, recv);
	};

	reply_init(&recv.reply, call);
};

fn endpoint_open(cap: *caps::capability) ((*endpoint, *ep_state) | errno) = {
	if (!caps::istype(cap, ctype::ENDPOINT)) {
		return EWRONGTYPE;
	};
	const ep = cap: *endpoint;
	return (ep, ep.state);
};

fn endpoint_get_memory(cap: *caps::capability) *memory_header = {
	const (_, state) = endpoint_open(cap)!;
	return memory_from_phys(mmu::kernel_tophys(state));
};

export const endpoint_ctable = caps::ctable {
	destroy = &endpoint_destroy,
	copy = &endpoint_copy,
	move = &caps::move_generic,
};

fn endpoint_destroy(cap: *caps::capability) (void | errno) = {
	const (_, state) = endpoint_open(cap)!;
	const phys = mmu::kernel_tophys(state);
	const mem = memory_from_phys(phys);
	const locked = memory_lock(mem);
	defer memory_unlock(locked);
	return endpoint_destroy_unlocked(locked, cap);
};

fn endpoint_destroy_unlocked(
	locked: *locked_memory_header,
	cap: *caps::capability,
) (void | errno) = {
	const (_, state) = endpoint_open(cap)!;
	const phys = mmu::kernel_tophys(state);

	sync::acquire(&state.callq.lock);
	sync::acquire(&state.recvq.lock);
	defer {
		sync::release(&state.callq.lock);
		sync::release(&state.recvq.lock);
	};

	if (!memory_unref(locked, phys)) {
		return;
	};

	for (state.recvq.head != null) {
		const task = blockq_get_task(state.recvq.head: *types::list);
		task_unblock(&state.recvq, task);
		arch::set_abi_result(task, EDESTROYED);
	};

	for (state.callq.head != null) {
		const task = blockq_get_task(state.callq.head: *types::list);
		task_unblock(&state.callq, task);
		arch::set_abi_result(task, EDESTROYED);
	};
};

fn endpoint_copy(
	dest: *caps::cslot,
	src: const *caps::capability,
) (void | errno) = {
	const (_, state) = endpoint_open(src)!;
	const phys = mmu::kernel_tophys(state);
	memory_ref(phys)?;
	return caps::copy_generic(dest, src);
};
