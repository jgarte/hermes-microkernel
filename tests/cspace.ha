use hermes;
use rt;
use uapi::{ctype};

@test fn cspace::DESTROY() void = {
	const page = memory_alloc(ctype::PAGE)!;
	assert(rt::sys_ident(page)! == ctype::PAGE, "expected to allocate page");
	hermes::destroy(page)!;
	assert(rt::sys_ident(page)! == ctype::NULL, "expected page to be destroyed");
};

@test fn cspace::destroy_cspace() void = {
	const cspace = memory_alloc(ctype::CSPACE, 8)!;
	defer hermes::destroy(cspace)!;
	assert(rt::sys_ident(cspace)! == ctype::CSPACE);

	// TODO: Test destruction of in-use cspace
};

@test fn cspace::move() void = {
	const page = memory_alloc(ctype::PAGE)!;
	defer hermes::destroy(page)!;

	const page2 = capalloc();
	hermes::move(page2, page)!;
	assert(rt::sys_ident(page)! == ctype::NULL);
	assert(rt::sys_ident(page2)! == ctype::PAGE);
};
