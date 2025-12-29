use errors::{errno};
use rt;
use uapi;
use uapi::{task_func};

// Sets the guard bits on the cspace associated with a task.
export fn task_set_guard(
	task: uapi::caddr,
	guard: u32,
	bits: u8,
) (void | errno) = {
	rt::check_void(rt::sys_call(
		task | task_func::SET_GUARD << 32,
		guard, bits))?;
};

// Configures the cspace and vspace associated with a task.
export fn task_configure(
	task: uapi::caddr,
	cspace: uapi::caddr,
	vspace: uapi::caddr,
) (void | errno) = {
	rt::check_void(rt::sys_call(
		task | task_func::CONFIGURE << 32,
		cspace, vspace))?;
};

// Configures the fault endpoint associated with a task.
export fn task_configure_fault(
	task: uapi::caddr,
	fault: uapi::caddr,
) (void | errno) = {
	rt::check_void(rt::sys_call(
		task | task_func::CONFIGURE_FAULT << 32,
		fault))?;
};

// Suspends a task.
export fn task_suspend(task: uapi::caddr) (void | errno) = {
	rt::check_void(rt::sys_call(task | task_func::SUSPEND << 32))?;
};

// Resumes a task.
export fn task_resume(task: uapi::caddr) (void | errno) = {
	rt::check_void(rt::sys_call(task | task_func::RESUME << 32))?;
};

// Reads the registers associated with a task, which must be suspended.
export fn task_read_registers(
	task: uapi::caddr,
	ctx: *uapi::context,
) (void | errno) = {
	rt::check_void(rt::sys_call(
		task | task_func::READ_REGISTERS << 32,
		ctx))?;
};

// Writes the registers associated with a task, which must be suspended.
export fn task_write_registers(
	task: uapi::caddr,
	ctx: const *uapi::context,
) (void | errno) = {
	rt::check_void(rt::sys_call(
		task | task_func::WRITE_REGISTERS << 32,
		ctx))?;
};

// Sets the affinity of a task.
export fn task_set_affinity(task: uapi::caddr, cpu: u32) (void | errno) = {
	rt::check_void(rt::sys_call(
		task | task_func::SET_AFFINITY << 32,
		cpu))?;
};

// Unsets the affinity of a task.
export fn task_unset_affinity(task: uapi::caddr) (void | errno) = {
	rt::check_void(rt::sys_call(task | task_func::UNSET_AFFINITY << 32))?;
};
