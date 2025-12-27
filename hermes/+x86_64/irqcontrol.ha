use errors::{errno};
use rt;
use uapi;
use uapi::{irqcontrol_func};

// Issues an IRQ capability.
export fn irqcontrol_issue(
	irqctl: uapi::caddr,
	irq: uapi::caddr,
	vec: u8,
) (void | errno) = {
	rt::check_void(rt::sys_call(
		irqctl | irqcontrol_func::ISSUE << 32,
		irq, vec))?;
};
