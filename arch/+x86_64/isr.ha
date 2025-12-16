use arch::x86_64;
use arch::x86_64::{irq};
use log;
use mmu;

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
	if (irq < 32) {
		pic_unmask(irq);
	};

	handler.next = irq_handlers[irq];
	irq_handlers[irq] = handler;
	handler.func = func;
	handler.user = user;
};

// Acknowledge an interrupt.
export fn irq_ack(irq: u8) void = {
	pic_eoi(irq);
};

fn pic_dispatch(irq: u8) void = {
	if (irq == 7 || irq == 15) {
		// Spurious IRQ
		// TODO: handle these properly (check the PIC's ISR)
		pic_eoi(irq);
		return;
	};

	irq_dispatch(irq);
};

fn irq_dispatch(irq: u8) void = {
	const cur = irq_handlers[irq];
	if (cur == null) {
		log::printfln("Warning: IRQ {} unhandled", irq);
		return;
	};

	for (cur != null; cur = (cur: *irq_handler).next) {
		const cur = cur: *irq_handler;
		const func = cur.func as *irq_handler_func;
		func(irq, cur.user);
	};
};

fn gp_fault(ctx: *context) void = {
	log_context(ctx, "General protection fault");
	abort("General protection fault");
};

fn page_fault(ctx: *context) void = {
	log_context(ctx, "Page fault");
	const table = x86_64::rdcr3();
	const addr = x86_64::rdcr2();
	log_page_tables(table: uintptr, addr: uintptr);
	abort("Page fault");
};

fn nmi(ctx: *context) void = {
	const self = getcpu();
	log::printfln("CPU {}: halt (NMI)", self.id);
	x86_64::halt();
};

fn ud(ctx: *context) void = {
	log_context(ctx, "Undefined instruction");
	abort("Undefined instruction");
};

fn de(ctx: *context) void = {
	log_context(ctx, "Divide by zero");
	abort("Divide by zero");
};

fn xm(ctx: *context) void = {
	log_context(ctx, "Floating point exception");
	abort("Floating point exception");
};

export fn isr_handler(ctx: *context) *context = {
	const intno = ctx.intno: u8;
	let cpu = getcpu();
	timestamp(cpu, &cpu.stats.kern);
	defer timestamp(cpu, &cpu.stats.user);

	switch (intno) {
	case irq::NMI =>
		nmi(ctx);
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
	case irq::SPUR =>
		void; // Ignore spurious interrupt
	case irq::IPI =>
		handle_ipi(ctx);
	case =>
		if (ctx.intno >= 32 && ctx.intno < 48) {
			const irq = (ctx.intno - 32): u8;
			pic_dispatch(irq);
		} else {
			irq_dispatch(ctx.intno: u8);
		};
	};

	return ctx;
};
