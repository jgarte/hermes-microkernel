use rt;

// Yields the current task's time slice.
export fn schedule() void = {
	rt::sys_schedule();
};
