use errors::{errno, ENOMEM};
use hermes;
use rt;
use uapi;
use uapi::{memory_func, ctype};

@test fn memory::ALLOC() void = {
	const caddr = capalloc();
	const mem = rt::bootinfo.memory.start;
	assert(hermes::memory_alloc(mem, caddr, ctype::PAGE)! == 1,
		"Expected memory allocation to succeed");
	assert(rt::sys_ident(caddr)! == ctype::PAGE, "Expected to allocate page");

	const mem2 = capalloc();
	hermes::memory_alloc(mem, mem2, ctype::MEMORY, 16)!;

	// 15 to account for one page of overhead for bitmap etc
	assert(hermes::memory_get_free_pages(mem2)! == 15,
		"Expected memory capability to have 15 free pages");

	for (let i = 0z; i < 15; i += 1) {
		const caddr = capalloc();
		hermes::memory_alloc(mem2, caddr, ctype::PAGE)!;
	};

	assert(hermes::memory_alloc(mem2, capalloc(), ctype::PAGE)
		as errno == ENOMEM, "Expected out of memory");
};
