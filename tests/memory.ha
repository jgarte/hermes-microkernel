use errors::{errno, ENOMEM, ERANGE, EEXIST};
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
	assert(hermes::memory_alloc(mem, caddr, ctype::PAGE)
		as errno == EEXIST, "Should not be able to allocate with occupied cslot");

	const mem2 = capalloc();
	assert(hermes::memory_alloc(mem, mem2, ctype::MEMORY, 1)
		as errno == ERANGE, "Should not be able to allocate MEMORY cap of one page in length");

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
