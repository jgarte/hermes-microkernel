// Size of a page on this target.
export def PAGESIZE = 4096;

// Minimum interrupt vector available to userspace.
export def VECTOR_MIN: u8 = 32;

// Maximum interrupt vector available to userspace.
export def VECTOR_MAX: u8 = 250;

// Maximum legacy IRQ available to userspace.
export def IRQ_MAX: u8 = 16;

// VSpace mapping flags.
export type map_flag = enum u64 {
	// Generic
	R = 0,		// Read
	W = 1 << 0,	// Write
	X = 1 << 1,	// Execute
	A = 1 << 2,	// Accessed
	D = 1 << 3,	// Dirty
	// Arch-specific
	PWT = 1 << 16,	// Page write through
	PCD = 1 << 17,	// Page cache disable

	RW = R | W,
	RX = R | X,
	VALID_FLAGS = W | X | A | D | PWT | PCD,
};

// Platform registers.
export type context = struct {
	fs: u64,		// 0
	fsbase: u64,		// 8

	r15: u64,		// 16
	r14: u64,		// 24
	r13: u64,		// 32
	r12: u64,		// 40
	r11: u64,		// 48
	r10: u64,		// 56
	r9: u64,		// 64
	r8: u64,		// 72
	rbp: u64,		// 80
	rdi: u64,		// 88
	rsi: u64,		// 96
	rdx: u64,		// 104
	rcx: u64,		// 112
	rbx: u64,		// 120
	rax: u64,		// 128

	vec: u64,		// 136
	errcode: u64,		// 144

	rip: u64,		// 152
	cs: u64,		// 160
	rflags: u64,		// 168
	rsp: u64,		// 176
	ss: u64,		// 184
};				// 192 (end)
