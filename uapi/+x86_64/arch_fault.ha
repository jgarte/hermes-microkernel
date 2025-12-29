// Types of faults generated on this platform.
export type fault = enum u64 {
	// General protection fault
	GP,
	// Page fault
	// r1: error code
	// r2: faulting address
	PF,
	// Undefined instruction
	UD,
	// Division error
	DE,
	// Floating point error
	XM,
};
