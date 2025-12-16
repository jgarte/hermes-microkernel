use errors::{errno};
use rt;
use uapi;

// Retrieves timing statistics for the given CPU.
export fn cpu_stat(id: u32, stat: *uapi::cpu_stat) (void | errno) = {
	return rt::sys_cpu_stat(id, stat);
};
