use arch::x86_64;
use arch::x86_64::{irq};

let irq_handlers: [256]nullable *irq_handler = [null...];

// An IRQ handler can be registered with [[install_irq]] to be called upon
// receiving a matching IRQ.
export type irq_handler_func = fn(
	irq: u8,
	user: nullable *opaque,
) void;

export type irq_handler = struct {
	func: nullable *irq_handler_func,
	user: nullable *opaque,
	next: nullable *irq_handler,
};

// Installs an IRQ handler for the given IRQ.
export fn install_irq(
	handler: *irq_handler,
	irq: u8,
	func: *irq_handler_func,
	user: nullable *opaque = null,
) void = {
	pic_unmask(irq);

	handler.next = irq_handlers[irq];
	irq_handlers[irq] = handler;
	handler.func = func;
	handler.user = user;
};

// Acknowledge an interrupt.
export fn irq_ack(irq: u8) void = {
	pic_eoi(irq);
};

fn irq_handler_dispatch(ctx: *context, irq: u8) void = {
	if (irq == 7 || irq == 15) {
		// Spurious IRQ
		// TODO: handle these properly (check the PIC's ISR)
		pic_eoi(irq);
		return;
	};

	let cur = irq_handlers[irq];
	if (cur == null) {
		// TODO: Log the unhandled IRQ
		pic_eoi(irq);
		return;
	};

	for (cur != null; cur = (cur: *irq_handler).next) {
		const cur = cur: *irq_handler;
		const func = cur.func as *irq_handler_func;
		func(irq, cur.user);
	};
};

fn gp_fault(ctx: *context) void = {
	abort(); // TOOD
};

fn page_fault(ctx: *context) void = {
	abort(); // TODO
};

fn ud(ctx: *context) void = {
	abort(); // TODO: undefined instruction
};

fn de(ctx: *context) void = {
	abort(); // TODO: division error
};

fn xm(ctx: *context) void = {
	abort(); // TODO: FP exception
};

export fn isr_handler(ctx: *context) *context = {
	const intno = ctx.intno: u8;
	switch (intno) {
	case irq::DF =>
		abort("Double fault");
	case irq::GP =>
		gp_fault(ctx);
	case irq::PF =>
		page_fault(ctx);
	case irq::UD =>
		ud(ctx);
	case irq::DE =>
		de(ctx);
	case irq::XM =>
		xm(ctx);
	case =>
		if (ctx.intno >= 32 && ctx.intno < 48) {
			const irq = (ctx.intno - 32): u8;
			irq_handler_dispatch(ctx, irq);
		} else {
			abort("Unexpected interrupt");
		};
	};

	return ctx;
};
