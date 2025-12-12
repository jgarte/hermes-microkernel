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
};
