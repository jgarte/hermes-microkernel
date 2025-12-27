use caps;
use errors::{errno, ENOTSUP};
use res;
use uapi;

fn sys_call_irq(
	irq: *caps::cslot,
	user: u32,
	ap: valist,
) (u64 | errno) = {
	const func = user: uapi::irq_func;
	const cspace = get_cspace();
	switch (func) {
	case uapi::irq_func::CONFIGURE =>
		const caddr = vaarg(ap, uapi::caddr);
		const note = res::cspace_resolve(cspace, caddr)?;
		res::irq_configure(irq, note)?;
		return 0u64;
	case uapi::irq_func::ACK =>
		res::irq_ack(irq)?;
		return 0u64;
	case =>
		return ENOTSUP;
	};
};
