use hermes;
use rt;
use uapi;
use uapi::{memory_func, ctype};

@test fn memory::ALLOC() void = {
	const caddr = capalloc();
	const mem = rt::bootinfo.memory.start;
	assert(hermes::memory_alloc(mem, caddr, ctype::PAGE)! == 1);
	assert(rt::sys_ident(caddr)! == ctype::PAGE);
};
