use arch::dev;
use arch::x86_64;
use arch::x86_64::{irq};
use debug;
use log;
use mmu;

// Prints a [[context]] structure to the kernel log.
export fn log_context(ctx: *context, reason: str = "fault") void = {
	log::printfln("\nCPU {}: {}", getcpu().id, reason);
	log::printfln("{:.2x} cs {:.2x} ss {} intno {:.16x} errcode",
		ctx.cs, ctx.ss, ctx.intno, ctx.errcode);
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
	log::printfln("{:.16x} cr0    {:.16x} cr2    {:.16x} cr3",
		x86_64::rdcr0(), x86_64::rdcr2(), x86_64::rdcr3());
	log::printfln("{:.16x} cr4", x86_64::rdcr4());

	let fp = debug::stackframe {
		fp = ctx.rbp: uintptr: nullable *debug::stackframe,
		ip = ctx.rip: uintptr,
	};
	log::print_backtrace(fp);
};

// Logs all of the page table structures associated with a virtual address.
export fn log_page_tables(table_phys: uintptr, vaddr: uintptr) void = {
	const pml4e = mmu::getpml4e(table_phys, vaddr);
	log::printfln("Paging table entries via {:x} / vaddr {:x}:", table_phys, vaddr);
	defer log::println();
	log::printf("\t0x{:x} => ", *pml4e: u64);

	match (mmu::getpdpte(table_phys, vaddr)) {
	case let pdpte: *x86_64::pdpte =>
		log::printf("0x{:x} => ", *pdpte: u64);
	case null =>
		log::printf("(null)");
		return;
	};

	match (mmu::getpde(table_phys, vaddr)) {
	case let pde: *x86_64::pde =>
		log::printf("0x{:x} => ", *pde: u64);
	case null =>
		log::printf("(null)");
		return;
	};

	match (mmu::getpte(table_phys, vaddr)) {
	case let pte: *x86_64::pte =>
		log::printf("0x{:x}", *pte: u64);
	case null =>
		log::printf("(null)");
		return;
	};
};

// Called via rt+hermes::target_abort
export fn target_abort(path: *str, line: u64, col: u64, msg: str) never = {
	const self = getcpu();
	log::printfln("CPU {}: {}:{}:{}: abort: {}",
		self.id, *path, line, col, msg);

	const fp = debug::walk();
	log::print_backtrace(fp);

	// Halt other CPUs
	for (let cpu &.. cpus) {
		if (cpu == self) {
			continue;
		};
		dev::lapic_send_ipi(cpu.lapic, dev::APIC_ICR_NMI);
	};

	log::printfln("CPU {}: halt (abort)", self.id);
	x86_64::halt();
};
