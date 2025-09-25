use arch;
use errno::{errno};
use res;

fn arch_load_uimage(ld: *loader) (void | errno) = {
	const regs = arch::context {
		rsp = INIT_STACK_ADDR,
		rdi = INIT_BOOTINFO_ADDR,
		rip = ld.header.e_entry,
		...
	};
	res::task_set_registers(ld.task, &regs)!;
};
