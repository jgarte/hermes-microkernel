// CPU usage statistics.
export type cpu_stats = struct {
	idle: u64,
	user: u64,
	kern: u64,
};

// Task usage statistics.
export type task_stats = struct {
	time: u64,
	// TODO: Also collect time spent on this task in the kernel?
};
