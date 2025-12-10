use arch;
use errors::{errno};
use caps;
use res;
use res::{map_flag};

// Userspace-supplied address. Use via [[user_read]] and [[user_write]].
export type uaddr = uintptr;

// A capability address.
export type caddr = u32;

fn sys_return_void(result: (void | errno)) (u64, u64) = {
	match (result) {
	case void =>
		return (0, 0);
	case let err: errno =>
		return (err, 0);
	};
};

fn sys_return_u64(result: (u64 | errno)) (u64, u64) = {
	match (result) {
	case let u: u64 =>
		return (0, u);
	case let err: errno =>
		return (err, 0);
	};
};

// Returns the task that initiated this syscall.
fn get_task() *res::task_state = {
	return arch::getcpu().task: *res::task_state;
};

// Returns the vspace associated with the current task.
fn get_vspace() *caps::capability = {
	return &get_task().vspace;
};

// Returns the vspace associated with the current task.
fn get_cspace() *caps::capability = {
	return &get_task().cspace;
};

// Validates a userspace-supplied address range and returns a slice for reading.
fn user_read(addr: uaddr, length: size) (const []u8 | errno) = {
	const vspace = get_vspace();
	res::vspace_validate_user(vspace, addr, length)?;
	return (addr: *[*]u8)[..length];
};

// Validates a userspace-supplied address range and returns a slice for writing.
fn user_write(addr: uaddr, length: size) ([]u8 | errno) = {
	const vspace = get_vspace();
	res::vspace_validate_user(vspace, addr, length, map_flag::W)?;
	return (addr: *[*]u8)[..length];
};
