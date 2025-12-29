use arch::dev;
use arch::x86_64;
use arch::x86_64::{exception};
use log;
use mmu;
use uapi;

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

// Forward declaration
fn res::irq_deliver(vec: u8) bool;
fn res::handle_fault(fault: uapi::fault, ...) never;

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
		gp(ctx);
	case exception::PF =>
		pf(ctx);
	case exception::UD =>
		ud(ctx);
	case exception::DE =>
		de(ctx);
	case exception::XM =>
		xm(ctx);
	case =>
		match (irq_handlers[vec]) {
		case let irq: *irq_handler =>
			irq.func(vec, irq.user);
		case null =>
			if (res::irq_deliver(vec)) {
				return ctx;
			};
			unhandled_irq(cpu, vec);
		};
	};

	return ctx;
};

fn unhandled_irq(cpu: *cpu, vec: u8) void = {
	if (feat & machflag::ACPI != 0) {
		if (vec == VEC_APIC_SPUR) {
			return;
		};

		dev::apic_eoi();
	} else if (vec < 32 || vec >= 48) {
		const irq = vec - 32;
		// TODO: Detect spurious interrupts properly from PIC
		if (irq == 7 || irq == 15) {
			return;
		};

		pic_eoi(irq);
	};

	log::printfln("CPU {}: Unhandled IRQ {}", cpu.id, vec);
};

fn nmi(ctx: *context) void = {
	const self = getcpu();
	log::printfln("CPU {}: halt (NMI)", self.id);
	x86_64::halt();
};

fn gp(ctx: *context) void = {
	if (is_kernel(ctx)) {
		log_context(ctx, "General protection fault");
		abort("General protection fault");
	};
	res::handle_fault(uapi::fault::GP, 0, 0);
};

fn pf(ctx: *context) void = {
	if (is_kernel(ctx)) {
		log_context(ctx, "Page fault");
		const table = x86_64::rdcr3();
		const addr = x86_64::rdcr2();
		log_page_tables(table: uintptr, addr: uintptr);
		abort("Page fault");
	};

	const addr = x86_64::rdcr2();
	res::handle_fault(uapi::fault::PF, ctx.errcode, addr);
};

fn ud(ctx: *context) void = {
	if (is_kernel(ctx)) {
		log_context(ctx, "Undefined instruction");
		abort("Undefined instruction");
	};
	res::handle_fault(uapi::fault::UD, 0, 0);
};

fn de(ctx: *context) void = {
	if (is_kernel(ctx)) {
		log_context(ctx, "Divide by zero");
		abort("Divide by zero");
	};
	res::handle_fault(uapi::fault::DE, 0, 0);
};

fn xm(ctx: *context) void = {
	if (is_kernel(ctx)) {
		log_context(ctx, "Floating point exception");
		abort("Floating point exception");
	};
	res::handle_fault(uapi::fault::XM, 0, 0);
};
