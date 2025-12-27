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
	case uapi::irqcontrol_func::ISSUE_IRQ =>
		const caddr = vaarg(ap, uapi::caddr);
		const irq = vaarg(ap, u8);
		let slot = res::cspace_resolve(cspace, caddr)?;
		res::irqcontrol_issue_irq(irqctl, slot, irq)?;
		return 0u64;
	case uapi::irqcontrol_func::ISSUE_IOAPIC =>
		return ENOTSUP; // TODO
	case uapi::irqcontrol_func::ISSUE_MSI =>
		return ENOTSUP; // TODO
	case =>
		return ENOTSUP;
	};
};
