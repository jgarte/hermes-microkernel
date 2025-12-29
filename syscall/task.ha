use caps;
use errors::{errno, ENOTSUP};
use res;
use types;
use uapi;
use uapi::{ctype};

fn sys_call_task(
	task: *caps::cslot,
	user: u32,
	ap: valist,
) (u64 | errno) = {
	const func = user: uapi::task_func;
	switch (func) {
	case uapi::task_func::SET_GUARD =>
		// set_guard(guard: u32, bits: u8)
		const guard = vaarg(ap, uint);
		const bits = vaarg(ap, u8);
		res::task_set_guard(task, guard, bits)?;
		return 0u64;
	case uapi::task_func::CONFIGURE =>
		// configure(cspace: caddr or ~0, vspace: caddr or ~0)
		const cspace = get_cspace();
		const cspace_addr = vaarg(ap, uapi::caddr);
		const vspace_addr = vaarg(ap, uapi::caddr);
		const task_cspace = switch (cspace_addr) {
		case types::U32_MAX =>
			yield null;
		case =>
			yield res::cspace_resolve(cspace, cspace_addr)?;
		};
		const task_vspace = switch (vspace_addr) {
		case types::U32_MAX =>
			yield null;
		case =>
			yield res::cspace_resolve(cspace, vspace_addr)?;
		};
		res::task_configure(task, task_cspace, task_vspace)?;
		return 0u64;
	case uapi::task_func::CONFIGURE_FAULT =>
		const cspace = get_cspace();
		const fault_addr = vaarg(ap, uapi::caddr);
		const fault = switch (fault_addr) {
		case types::U32_MAX =>
			yield null;
		case =>
			yield res::cspace_resolve(cspace, fault_addr)?;
		};
		res::task_configure_fault(task, fault)?;
		return 0u64;
	case uapi::task_func::SUSPEND =>
		res::task_suspend(task)?;
		return 0u64;
	case uapi::task_func::RESUME =>
		res::task_resume(task)?;
		return 0u64;
	case uapi::task_func::READ_REGISTERS =>
		// read_registers(ctx: *uapi::context)
		const uaddr = vaarg(ap, uaddr);
		let ubuf = user_write(uaddr, size(uapi::context))?;
		let uctx = &ubuf[0]: *uapi::context;
		res::task_read_registers(task, uctx)?;
		return 0u64;
	case uapi::task_func::WRITE_REGISTERS =>
		// write_registers(ctx: *uapi::context)
		const uaddr = vaarg(ap, uaddr);
		const ubuf = user_read(uaddr, size(uapi::context))?;
		const uctx = &ubuf[0]: *uapi::context;
		res::task_write_registers(task, uctx)?;
		return 0u64;
	case uapi::task_func::SET_AFFINITY =>
		// set_affinity(cpu_id)
		const cpu = vaarg(ap, u32);
		res::task_set_affinity(task, cpu)?;
		return 0u64;
	case uapi::task_func::UNSET_AFFINITY =>
		// unset_affinity()
		res::task_unset_affinity(task)?;
		return 0u64;
	case =>
		return ENOTSUP;
	};
};
