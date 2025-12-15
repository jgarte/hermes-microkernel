use errors::{errno, EBUSY};
use hermes;
use rt;
use test;
use uapi;
use uapi::{ctype};

@test fn cspace::DESTROY() void = {
	const page = test::memory_alloc(ctype::PAGE)!;
	assert(rt::sys_ident(page)! == ctype::PAGE, "expected to allocate page");
	hermes::destroy(page)!;
	assert(rt::sys_ident(page)! == ctype::NULL, "expected page to be destroyed");
};

@test fn cspace::destroy_cspace() void = {
	const cspace = test::memory_alloc(ctype::CSPACE, 8)!;
	assert(rt::sys_ident(cspace)! == ctype::CSPACE);

	const page = test::cspace_relative(cspace, 0);
	test::memory_alloc(ctype::PAGE, 0, page)!;
	assert(rt::sys_ident(page)! == ctype::PAGE);

	assert(hermes::destroy(cspace) as errno == EBUSY,
		"should not be able to destroy cspace with occupied slots");

	hermes::destroy(page)!;
	hermes::destroy(cspace)!;
};

@test fn cspace::COPY() void = {
	const page = test::memory_alloc(ctype::PAGE)!;
	defer hermes::destroy(page)!;

	const page2 = test::capalloc();
	hermes::copy(page2, page)!;
	defer hermes::destroy(page2)!;

	assert(rt::sys_ident(page)! == ctype::PAGE);
	assert(rt::sys_ident(page2)! == ctype::PAGE);
};

@test fn cspace::MOVE() void = {
	const page = test::memory_alloc(ctype::PAGE)!;
	defer hermes::destroy(page)!;

	const page2 = test::capalloc();
	hermes::move(page2, page)!;
	assert(rt::sys_ident(page)! == ctype::NULL);
	assert(rt::sys_ident(page2)! == ctype::PAGE);
};
