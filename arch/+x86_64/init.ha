use arch::dev;
use arch::x86_64;
use log;
use time;

// Rate at which scheduler preemption should occur.
export def PREEMPT_HZ = 250;

// Forward declaration
fn arch::syscall() void; // entry.s

// Flags indicating the availability of machine features
export type machflag = enum u64 {
	NONE	= 0,
	SSE	= 1 << 0,
	PCID	= 1 << 1,
	NX      = 1 << 2,
	ACPI	= 1 << 3,
};

// Cache of detected machine features
export let feat = machflag::NONE;

// Initializes MSRs and other state for a given CPU.
export fn bootstrap(cpu: *cpu) void = {
	let cr0 = x86_64::rdcr0();
	let cr4 = x86_64::rdcr4();

	if (cpu == &cpus[0]) {
		feature_detect();
	};

	// Enable SSE
	if (feat & machflag::SSE != 0) {
		cr0 = cr0 & ~(1 << 2) | 1 << 1;
		cr4 |= x86_64::CR4_OSFXSR | x86_64::CR4_OSXMMEXCPT;
	};

	// Enable PCID
	if (feat & machflag::PCID != 0) {
		cr4 |= x86_64::CR4_PCIDE;
	};

	// Enable NX bit
	if (feat & machflag::NX != 0) {
		let efer = x86_64::rdmsr(x86_64::MSR_EFER);
		efer |= x86_64::MSR_EFER_NX;
		x86_64::wrmsr(x86_64::MSR_EFER, efer);
	};

	cr0 &= ~(x86_64::CR0_CD | x86_64::CR0_NW);
	cr4 &= ~x86_64::CR4_TSD; // Allow rdtsc from userspace
	cr4 |= x86_64::CR4_PGE;
	x86_64::wrcr0(cr0);
	x86_64::wrcr4(cr4);

	init_idt(cpu);
	init_gdt(cpu);
	init_tss(cpu, cpu.stack);
	init_pic();

	x86_64::lgdt(&cpu.gdt, NGDT);
	x86_64::ltr(SEG_TSS: u16 << 3);

	x86_64::lseg(SEG_KDATA: u16 << 3);
	x86_64::lidt(&cpu.idt);

	x86_64::wrmsr(x86_64::MSR_IA32_KERNEL_GS_BASE, cpu: uintptr: u64);
	x86_64::swapgs();

	let efer = x86_64::rdmsr(x86_64::MSR_EFER);
	efer |= 1; // Enable SCE
	x86_64::wrmsr(x86_64::MSR_EFER, efer);

	// Set up MSRs for syscalls etc
	x86_64::wrmsr(x86_64::MSR_IA32_STAR, 0x08 << 32 | 0x13 << 48);
	x86_64::wrmsr(x86_64::MSR_IA32_LSTAR, &arch::syscall: uintptr: u64);

	// Disable interrupts during syscalls
	x86_64::wrmsr(x86_64::MSR_IA32_FMASK, (1 << 8) | (1 << 9));
};

// Initialize the APIC on the local CPU.
export fn init_apic() void = {
	const apic_base = x86_64::rdmsr(x86_64::MSR_APIC_BASE_ADDR);
	x86_64::wrmsr(x86_64::MSR_APIC_BASE_ADDR,
		apic_base | x86_64::MSR_APIC_BASE_APIC_ENABLE);

	static let timer_configured = false;
	if (!timer_configured) {
		dev::apic_configure_timer(PREEMPT_HZ);
		timer_configured = true;
	};

	static let ipi_configured = false;
	if (!ipi_configured) {
		static let ipi_irq: irq_handler = @undefined;
		install_irq(&ipi_irq, VEC_APIC_IPI, &on_ipi);
		ipi_configured = true;
	};

	// Set spurious interrupt to 0xFF and enable
	dev::lapic_write(0xF0, 0x1FF);
};

fn feature_detect() void = {
	let cpuid = x86_64::cpuid_out { ... };
	x86_64::cpuid(x86_64::CPUID_FEAT, &cpuid);

	if (cpuid.ecx & x86_64::CPUID_FEAT_ECX_SSE3 != 0) {
		feat |= machflag::SSE;
	} else {
		log::println("Warning: SSE is not available");
	};

	if (cpuid.ecx & x86_64::CPUID_FEAT_ECX_PCID != 0) {
		feat |= machflag::PCID;
	} else {
		log::println("Warning: PCID is not available");
	};

	x86_64::cpuid(x86_64::CPUID_MISC_FEAT, &cpuid);
	if (cpuid.edx & (1 << 20) != 0) {
		feat |= machflag::NX;
	};

	init_tsc();
	log::printfln("TSC measured at {} MHz", time::get_rate() / 1000000);
};
