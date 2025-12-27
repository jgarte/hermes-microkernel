use caps;
use errors::{errno, ENOTSUP};
use uapi::{ctype};

fn arch_call(
	slot: *caps::cslot,
	user: u32,
	ap: valist,
) (u64 | errno) = {
	switch (caps::get_type(slot)) {
	case ctype::IOCONTROL =>
		return sys_call_iocontrol(slot, user, ap);
	case ctype::IOPORT =>
		return sys_call_ioport(slot, user, ap);
	case ctype::IRQCONTROL =>
		return sys_call_irqcontrol(slot, user, ap);
	case ctype::IRQ =>
		return sys_call_irq(slot, user, ap);
	case =>
		return ENOTSUP;
	};
};
