use arch::dev;
use arch::x86_64;
use arch::x86_64::{exception};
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
	func: *irq_handler_func,
	user: nullable *opaque,
	// XXX: wtf, again
	_: u64,
};

// Installs an IRQ handler for the given interrupt vector.
export fn install_irq(
	handler: *irq_handler,
	vec: u8,
	func: *irq_handler_func,
	user: nullable *opaque = null,
) void = {
	assert(irq_handlers[vec] == null, "Double mapping IRQ");

	if (feat & machflag::ACPI == 0) {
		pic_unmask(vec);
	};

	handler.func = func;
	handler.user = user;
	irq_handlers[vec] = handler;
};

export fn isr_handler(ctx: *context) *context = {
	const vec = ctx.vec: u8;
	let cpu = getcpu();
	timestamp(cpu, &cpu.stats.kern);
	defer timestamp(cpu, &cpu.stats.user);

	switch (vec) {
	case exception::NMI =>
		nmi(ctx);
	case exception::DF =>
		abort("Double fault");
	case exception::GP =>
		gp_fault(ctx);
	case exception::PF =>
		page_fault(ctx);
	case exception::UD =>
		ud(ctx);
	case exception::DE =>
		de(ctx);
	case exception::XM =>
		xm(ctx);
	case =>
		if (feat & machflag::ACPI != 0) {
			apic_dispatch(cpu, ctx.vec: u8);
		} else if (ctx.vec >= 32 && ctx.vec < 48) {
			const irq = (ctx.vec - 32): u8;
			pic_dispatch(cpu, irq);
		} else {
			log::printfln("CPU {}: Unhandled interrupt {}",
				cpu.id, vec);
		};
	};

	return ctx;
};

fn pic_dispatch(cpu: *cpu, irq: u8) void = {
	if (irq == 7 || irq == 15) {
		// Spurious IRQ
		// TODO: handle these properly (check the PIC's ISR)
		pic_eoi(irq);
		return;
	};

	const handler = irq_handlers[irq];
	if (handler == null) {
		log::printfln("CPU {}: Unhandled IRQ {}", cpu.id, irq);
		pic_eoi(irq);
		return;
	};

	dispatch(irq, handler);
};

fn apic_dispatch(cpu: *cpu, vec: u8) void = {
	if (vec == VEC_APIC_SPUR) {
		return;
	};

	const handler = irq_handlers[vec];
	if (handler == null) {
		log::printfln("CPU {}: Unhandled interrupt vector {}",
			cpu.id, vec);
		dev::apic_eoi();
		return;
	};

	dispatch(vec, handler);
};

fn dispatch(vec: u8, cur: nullable *irq_handler) void = {
	match (cur) {
	case let cur: *irq_handler =>
		cur.func(vec, cur.user);
	case null =>
		return;
	};
};

fn nmi(ctx: *context) void = {
	const self = getcpu();
	log::printfln("CPU {}: halt (NMI)", self.id);
	x86_64::halt();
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
