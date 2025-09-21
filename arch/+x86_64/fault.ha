use arch::dev;
use arch::x86_64;
use arch::x86_64::{irq};
use log;

// Prints a [[context]] structure to the kernel log.
export fn log_context(ctx: *context) void = {
	const cpu = getcpu();
	log::printfln("CPU {} cs {:.2x} ss {:.2x} intno {} errcode {:.16x}",
		cpu.id, ctx.cs, ctx.ss, ctx.intno, ctx.errcode);
	log::printfln("{:.16x} rip    {:.16x} rsp    {:.16x} rflags",
		ctx.rip, ctx.rsp, ctx.rflags);
	log::printfln("{:.16x} rax    {:.16x} rbx    {:.16x} rcx",
		ctx.rax, ctx.rbx, ctx.rcx);
	log::printfln("{:.16x} rdx    {:.16x} rsi    {:.16x} rdi",
		ctx.rdx, ctx.rsi, ctx.rdi);
	log::printfln("{:.16x} rbp    {:.16x} r8     {:.16x} r9 ",
		ctx.rbp, ctx.r8, ctx.r9);
	log::printfln("{:.16x} r10    {:.16x} r11    {:.16x} r12",
		ctx.r10, ctx.r11, ctx.r12);
	log::printfln("{:.16x} r13    {:.16x} r14    {:.16x} r15",
		ctx.r13, ctx.r14, ctx.r15);
};

// Called via rt+hermes::target_abort
export fn target_abort(path: *str, line: u64, col: u64, msg: str) never = {
	log::printfln("{}:{}:{}: abort: {}", *path, line, col, msg);

	// Halt other CPUs
	const self = getcpu();
	for (let cpu &.. cpus) {
		if (cpu == self) {
			continue;
		};
		dev::lapic_send_ipi(cpu.lapic, dev::APIC_ICR_NMI);
	};

	log::printfln("CPU {}: halt (abort)", self.id);
	x86_64::halt();
};
