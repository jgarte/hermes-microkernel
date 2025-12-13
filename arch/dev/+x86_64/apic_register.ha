// APIC ID register
export def APIC_IDR: u32 = 0x20;
// APIC version register
export def APIC_VR: u32 = 0x30;
// APIC Task Priority Register
export def APIC_TPR = 0x80;
// APIC Arbitrarion Priority Register
export def APIC_APR = 0x90;
// APIC Processor Priority Register
export def APIC_PPR = 0xA0;
// APIC End of Interrupt register
export def APIC_EOI = 0xB0;
// APIC Remote Read Register
export def APIC_RRR = 0xC0;
// APIC Logical Destination Register
export def APIC_LDR = 0xD0;
// APIC Destination Format Register
export def APIC_DFR = 0xE0;
// APIC Spurious Interrupt Vector Register
export def APIC_SIVR = 0xF0;
// APIC In-Service Register(s)
export def APIC_ISR = 0x100;
// APIC Trigger Mode Register(s)
export def APIC_TMR = 0x200;
// APIC Error Status Register
export def APIC_ESR = 0x280;
// APIC Interrupt Command Register (low bits)
export def APIC_ICR_LO = 0x300;
// APIC Interrupt Command Register (high bits)
export def APIC_ICR_HI = 0x310;
// APIC Timer local vector table entry
export def APIC_TimerLVTE = 0x320;
// APIC Thermal local vector table entry
export def APIC_ThermLVTE = 0x330;
// APIC Performance counter local vector table entry
export def APIC_PCLVTE = 0x340;
// APIC Local interrupt 0 vector table entry
export def APIC_LI0VTE = 0x350;
// APIC Local interrupt 1 vector table entry
export def APIC_LI1VTE = 0x360;
// APIC Error vector table entry
export def APIC_EVTE = 0x370;
// APIC Timer initial count register
export def APIC_TICR = 0x380;
// APIC Timer current count register
export def APIC_TCCR = 0x390;
// APIC Timer divide configuration register
export def APIC_TDCR = 0x3E0;
// APIC extended APIC feature register
export def APIC_EAFR = 0x400;
// APIC extended APIC control register
export def APIC_EACR = 0x410;
// APIC specific end of interrupt register
export def APIC_SEOIR = 0x420;
// APIC Interrupt enable register(s)
export def APIC_IER = 0x480;
// APIC Extended interrupt local vector table registers
export def APIC_EILVTR = 0x500;

export def APIC_ICR_FIXED : u32		= 0b000 << 8;
export def APIC_ICR_LOPRI: u32		= 0b001 << 8;
export def APIC_ICR_SMI: u32		= 0b010 << 8;
export def APIC_ICR_RREAD: u32		= 0b011 << 8;
export def APIC_ICR_NMI: u32		= 0b100 << 8;
export def APIC_ICR_INIT: u32		= 0b101 << 8;
export def APIC_ICR_STARTUP: u32	= 0b110 << 8;
export def APIC_ICR_EXTERNAL: u32	= 0b111 << 8;

export def APIC_LVT_TIMER_ONESHOT: u32		= 0b00 << 17;
export def APIC_LVT_TIMER_PERIODIC: u32		= 0b01 << 17;
export def APIC_LVT_TIMER_TSC_DEADLINE: u32	= 0b10 << 17;

export def APIC_LVT_TIMER_MASK: u32	= 0b00 << 16;
