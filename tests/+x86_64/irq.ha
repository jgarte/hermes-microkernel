use errors::{errno, EEXIST, ERANGE};
use hermes;
use test;
use uapi;

@test fn irqctl::ISSUE() void = {
	const irqctl = uapi::INIT_CADDR_IRQCONTROL;
	const irq = test::capalloc();

	assert(hermes::irqcontrol_issue(irqctl, irq, uapi::VECTOR_MIN - 1)
		as errno == ERANGE);
	assert(hermes::irqcontrol_issue(irqctl, irq, uapi::VECTOR_MAX + 1)
		as errno == ERANGE);

	hermes::irqcontrol_issue(irqctl, irq, uapi::VECTOR_MIN)!;
	defer hermes::destroy(irq)!;

	assert(hermes::irqcontrol_issue(irqctl, irq, uapi::VECTOR_MIN)
		as errno == EEXIST);
};
