use arch::x86_64;
use atomic;
use sync;
use time;
use types;
use uapi;

// Size of the kernel stack. 32 KiB.
export def KERNEL_STACK_SIZE: size = 32768;

export type cpu_stat = struct {
	uapi::cpu_stat,
	// Timestamp of the last time we switched contexts
	time: u64,
	// Pointer to stat field that needs to be updated next
	next: *u64,
};

// Local CPU state, stored in %gp
export type cpu = struct {
	cpu: nullable *cpu,
	// Kernel stack
	stack: uintptr,
	// User stack
	ustack: uintptr,
	// Currently executing userspace task
	task: nullable *context,

	id: u32,
	lapic: u32,
	gdt: [NGDT]u64,
	tss: x86_64::tss,
	idt: x86_64::idt,
	ipi: ipi_message,
	stats: cpu_stat,
	runq: types::list,
	runq_lock: sync::spinlock,
	pml4: uintptr,
	idle: u8,
	interruptable: u8,
};

// Returns the task currently running on the given CPU, or null if idle.
export fn get_task(cpu: *cpu) nullable *context = {
	return atomic::loadu64(&getcpu().task: *u64): uintptr: nullable *context;
};

// Sets the current CPU's task.
export fn set_task(ctx: nullable *context) void = {
	atomic::storeu64(&getcpu().task: *u64, ctx: uintptr: u64);
};

// entry.s relies on these offsets
static assert(offset((null: *cpu).stack) == 8);
static assert(offset((null: *cpu).ustack) == 16);
static assert(offset((null: *cpu).task) == 24);

// TODO: Implement more than 64 CPUs
export def MAX_CPU = 64;

let cpus_static: [MAX_CPU]cpu = [@undefined...];
export let cpus: []cpu = [];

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
			runq_lock = sync::SPINLOCK_INIT,
			stats = cpu_stat {
				next = @undefined,
				...
			},
			...
		})!;
	};
	cpus[n].stats.next = &cpus[n].stats.kern;
	cpus[n].cpu = &cpus[n];
	return &cpus[n];
};

// Grabs the flags for the currently executing system call.
export fn get_syscall_flags() u64 = {
	const stack = getcpu().stack: *[*]u64;
	// See arch/+x86_64/entry.s
	return stack[-4] >> 8;
};

// Prepares a [[uapi::cpu_desc]] to describe a [[cpu]].
export fn cpu_info(cpu: *cpu) uapi::cpu_desc = {
	return uapi::cpu_desc {
		id = cpu.id,
	};
};

// Updates the CPU time slice stats.
export fn timestamp(cpu: *cpu, next: *u64) void = {
	const now = time::get_ticks();
	*cpu.stats.next += now - cpu.stats.time;
	cpu.stats.time = now;
	cpu.stats.next = next;
};
