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

// Size of a page on this target.
export def PAGESIZE = 4096;
