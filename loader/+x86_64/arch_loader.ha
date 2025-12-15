use arch;
use errors::{errno};
use res;
use uapi;

fn arch_load_uimage(ld: *loader) (void | errno) = {
	const regs = arch::context {
		rsp = uapi::INIT_STACK_ADDR,
		rdi = uapi::INIT_BOOTINFO_ADDR,
		rip = ld.header.e_entry,
		...
	};
	res::task_write_registers(ld.task, &regs)!;
};
