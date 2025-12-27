use errors::{errno};
use rt;
use uapi;
use uapi::{irqcontrol_func};

// Issues an IRQ capability for a legacy IRQ.
export fn irqcontrol_issue_irq(
	irqctl: uapi::caddr,
	irq: uapi::caddr,
	irqno: u8,
) (void | errno) = {
	rt::check_void(rt::sys_call(
		irqctl | irqcontrol_func::ISSUE_IRQ << 32,
		irq, irqno))?;
};
