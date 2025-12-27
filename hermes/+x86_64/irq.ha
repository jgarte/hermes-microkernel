use errors::{errno};
use rt;
use uapi;
use uapi::{irq_func};

// Configures an IRQ to signal a notification.
export fn irq_configure(
	irq: uapi::caddr,
	note: uapi::caddr,
) (void | errno) = {
	rt::check_void(rt::sys_call(irq | irq_func::CONFIGURE << 32, note))?;
};

// Acknowledges an IRQ.
export fn irq_ack(
	irq: uapi::caddr,
) (void | errno) = {
	rt::check_void(rt::sys_call(irq | irq_func::ACK << 32))?;
};
