use arch::x86_64;
use sync;
use types;

// Size of the kernel stack. 32 KiB.
export def KERNEL_STACK_SIZE: size = 32768;

// Local CPU state, stored in %gp
export type cpu = struct {
	cpu: nullable *cpu,
	id: u32,
	lapic: u32,
	gdt: [NGDT]u64,
	tss: x86_64::tss,
	idt: x86_64::idt,
	stack: uintptr,
	ipi: ipi_message,
	runq: types::list,
};

// TODO: Implement more than 64 CPUs
export def MAX_CPU = 64;

let cpus_static: [MAX_CPU]cpu = [
	cpu { ... }...
];
let cpus: []cpu = [];

@init fn init() void = {
	cpus = cpus_static[..0];
};

// Gets the Nth CPU, or the current CPU if unset.
export fn getcpu(n: int = -1) *cpu = {
	if (n == -1) {
		return x86_64::rdgs(): uintptr: *cpu;
	};
	assert(n >= 0);
	for (len(cpus) <= n: size) {
		static append(cpus, cpu {
			ipi = ipi_message {
				lock = sync::SPINLOCK_INIT,
				...
			},
			...
		})!;
	};
	cpus[n].cpu = &cpus[n];
	return &cpus[n];
};
