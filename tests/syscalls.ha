use errors::{errno, EINVALCADDR, ENOSYS};
use rt;
use uapi;
use uapi::{ctype};
use log;

@test fn sys::ident() void = {
	assert(rt::sys_ident(uapi::INIT_CADDR_CSPACE)! == ctype::CSPACE,
		"Expected INIT_CADDR_CSPACE to have ctype::CSPACE");
	assert(rt::sys_ident(uapi::INIT_CADDR_VSPACE)! == ctype::VSPACE,
		"Expected INIT_CADDR_VSPACE to have ctype::VSPACE");
	assert(rt::sys_ident(uapi::INIT_CADDR_TASK)! == ctype::TASK,
		"Expected INIT_CADDR_TASK to have ctype::TASK");

	const mem_start = rt::bootinfo.memory.start,
		mem_end = rt::bootinfo.memory.end;
	for (let addr = mem_start; addr < mem_end; addr += 1) {
		const ct = rt::sys_ident(addr)!;
		assert(ct == ctype::MEMORY,
			"Expected bootinfo-supplied memory caps to have ctype::MEMORY");
	};

	assert(rt::sys_ident(~0) as errno == EINVALCADDR,
		"Expected error from out-of-range cslot");
};

@test fn sys::ENOSYS() void = {
	assert(rt::sys_enosys() as errno == ENOSYS);
};
