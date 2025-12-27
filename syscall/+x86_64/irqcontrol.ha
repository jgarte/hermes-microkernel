use caps;
use errors::{errno, ENOTSUP};
use res;
use uapi;

fn sys_call_irqcontrol(
	irqctl: *caps::cslot,
	user: u32,
	ap: valist,
) (u64 | errno) = {
	const func = user: uapi::irqcontrol_func;
	const cspace = get_cspace();
	switch (func) {
	case uapi::irqcontrol_func::ISSUE =>
		const caddr = vaarg(ap, uapi::caddr);
		const vec = vaarg(ap, u8);
		let slot = res::cspace_resolve(cspace, caddr)?;
		res::irqcontrol_issue(irqctl, slot, vec)?;
		return 0u64;
	case =>
		return ENOTSUP;
	};
};
