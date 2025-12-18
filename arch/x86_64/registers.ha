export fn rdcr0() u64;
export fn wrcr0(val: u64) void;
export fn rdcr2() u64;
export fn rdcr3() uintptr;
export fn wrcr3(addr: uintptr) void;
export fn rdcr4() u64;
export fn wrcr4(val: u64) void;
export fn rdgs() u64;

export def CR0_PE: u64 = 1 << 0;
export def CR0_MP: u64 = 1 << 1;
export def CR0_EM: u64 = 1 << 2;
export def CR0_TS: u64 = 1 << 3;
export def CR0_ET: u64 = 1 << 4;
export def CR0_NE: u64 = 1 << 5;
export def CR0_WP: u64 = 1 << 16;
export def CR0_AM: u64 = 1 << 18;
export def CR0_NW: u64 = 1 << 29;
export def CR0_CD: u64 = 1 << 30;
export def CR0_PG: u64 = 1 << 31;

export def CR4_OSFXSR: u64 = 1 << 9;
export def CR4_OSXMMEXCPT: u64 = 1 << 10;
export def CR4_PCIDE: u64 = 1 << 17;
export def CR4_TSD: u64 = 1 << 2;
export def CR4_PGE: u64 = 1 << 7;

// Read the specified MSR.
export fn rdmsr(msr: u32) u64;

// Write the specified MSR.
export fn wrmsr(msr: u32, value: u64) void;

// EFER (extended feature) model-specific register number.
export def MSR_EFER: u32 = 0xC0000080;

// EFER (extended feature) model-specific register number.
export def MSR_EFER_NX: u32 = 1 << 11;

// GSBASE MSR
export def MSR_IA32_GS_BASE = 0xC0000101;

// Kernel GSBASE MSR
export def MSR_IA32_KERNEL_GS_BASE = 0xC0000102;

// Syscall segments
export def MSR_IA32_STAR = 0xC0000081;

// Syscall entry point
export def MSR_IA32_LSTAR = 0xC0000082;

// Syscall flags mask
export def MSR_IA32_FMASK = 0xC0000084;

// APIC base address
export def MSR_APIC_BASE_ADDR = 0x0000001B;

export def MSR_APIC_BASE_BSP = 1 << 8;
export def MSR_APIC_BASE_2xAPIC_ENABLE = 1 << 10;
export def MSR_APIC_BASE_APIC_ENABLE = 1 << 11;
