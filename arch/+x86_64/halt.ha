use arch::x86_64;

// Halts the local CPU.
export fn halt() never = x86_64::halt();
