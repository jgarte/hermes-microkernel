use errors::{errno, ENOMEM, ERANGE, EEXIST, EBUSY};
use hermes;
use rt;
use test;
use uapi;
use uapi::{memory_func, ctype};

@test fn memory::ALLOC() void = {
	const page = test::memory_alloc(ctype::PAGE)!;
	assert(rt::sys_ident(page)! == ctype::PAGE, "expected to allocate page");
	assert(test::memory_alloc(ctype::PAGE, 0, page) as errno == EEXIST,
		"should not be able to allocate with occupied cslot");
	hermes::destroy(page)!;

	assert(test::memory_alloc(ctype::MEMORY, 1) as errno == ERANGE,
		"should not be able to allocate memory cap of one page in length");

	const mem = test::memory_alloc(ctype::MEMORY, 16)!;
	defer hermes::destroy(mem)!;

	// 15 to account for one page of overhead for bitmap etc
	assert(hermes::memory_get_free_pages(mem)! == 15,
		"expected memory capability to have 15 free pages");

	let page_caps: [15]uapi::caddr = [@undefined...];
	for (let caddr &.. page_caps) {
		*caddr = test::capalloc();
		hermes::memory_alloc(mem, *caddr, ctype::PAGE)!;
	};
	defer for (let caddr .. page_caps) {
		hermes::destroy(caddr)!;
	};

	assert(hermes::memory_alloc(mem, test::capalloc(), ctype::PAGE)
		as errno == ENOMEM, "expected out of memory");
};

@test fn memory::refcounts() void = {
	const mem = test::memory_alloc(ctype::MEMORY, 16)!;
	defer hermes::destroy(mem)!;

	const page = test::capalloc();
	hermes::memory_alloc(mem, page, ctype::PAGE)!;
	const page2 = test::capalloc();
	hermes::copy(page2, page)!;
	assert(rt::sys_ident(page)! == ctype::PAGE);
	assert(rt::sys_ident(page2)! == ctype::PAGE);

	const free_pages = hermes::memory_get_free_pages(mem)!;
	hermes::destroy(page)!;
	assert(hermes::memory_get_free_pages(mem)! == free_pages);
	hermes::destroy(page2)!;
	assert(hermes::memory_get_free_pages(mem)! == free_pages + 1);
};

@test fn memory::destroy() void = {
	const mem = test::memory_alloc(ctype::MEMORY, 16)!;
	const page = test::capalloc();
	hermes::memory_alloc(mem, page, ctype::PAGE)!;

	const copy = test::capalloc();
	hermes::copy(copy, mem)!;

	// Can destroy memory so long as a copy exists
	hermes::destroy(mem)!;

	// Cannot destroy last reference when there are outstanding allocations
	assert(hermes::destroy(copy) as errno == EBUSY,
		"should not be able to destroy busy memory");

	// Destroy the last allocation and then we can destroy the last
	// reference to the memory cap
	hermes::destroy(page)!;
	hermes::destroy(copy)!;
};
