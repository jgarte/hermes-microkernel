use errors::{errno};
use rt;
use uapi;
use uapi::{cspace_func};

let cspace: uapi::caddr = @undefined;

@init fn init() void = {
	cspace = uapi::INIT_CADDR_CSPACE;
};

// Sets the guard on a CSpace.
export fn cspace_set_guard(
	cspace: uapi::caddr,
	guard: u32,
	bits: u8,
) (void | errno) = {
	rt::check_void(rt::sys_call(
		cspace | cspace_func::SET_GUARD << 32,
		guard, bits))?;
};

// Copies a capability.
export fn cspace_copy(
	cspace: uapi::caddr,
	dest: uapi::caddr,
	src: uapi::caddr,
) (void | errno) = {
	rt::check_void(rt::sys_call(
		cspace | cspace_func::COPY << 32,
		dest, src))?;
};

// Copies a capability using the caller's cspace.
export fn copy(
	dest: uapi::caddr,
	src: uapi::caddr,
) (void | errno) = cspace_copy(cspace, dest, src);

// Moves a capability.
export fn cspace_move(
	cspace: uapi::caddr,
	dest: uapi::caddr,
	src: uapi::caddr,
) (void | errno) = {
	rt::check_void(rt::sys_call(
		cspace | cspace_func::MOVE << 32,
		dest, src))?;
};

// Moves a capability using the caller's cspace.
export fn move(
	dest: uapi::caddr,
	src: uapi::caddr,
) (void | errno) = cspace_move(cspace, dest, src);

// Destroys a capability.
export fn cspace_destroy(
	cspace: uapi::caddr,
	addr: uapi::caddr,
) (void | errno) = {
	rt::check_void(rt::sys_call(cspace | cspace_func::DESTROY << 32, addr))?;
};

// Destroys a capability in the caller's cspace.
export fn destroy(addr: uapi::caddr) (void | errno) =
	cspace_destroy(cspace, addr);

// Stores the current task's reply capability in the specified capability
// address of the specified cspace.
//
// See [[defer_reply]] for the appropriate usage during a [[recv]] call.
export fn cspace_store_reply(
	cspace: uapi::caddr,
	addr: uapi::caddr,
) (void | errno) = {
	rt::check_void(rt::sys_call(
		cspace | cspace_func::STORE_REPLY << 32,
		addr))?;
};

// Stores the current task's reply capability in the specified capability
// address of the current task's cspace.
//
// See [[defer_reply]] for the appropriate usage during a [[recv]] call.
export fn store_reply(addr: uapi::caddr) (void | errno) =
	cspace_store_reply(cspace, addr);
