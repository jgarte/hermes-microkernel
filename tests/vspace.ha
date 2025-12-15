use errors::{errno, EL1PT, EL2PT, EL3PT, EBUSY, EINVALID, EEXIST};
use hermes;
use test;
use uapi;
use uapi::{ctype, map_flag};

@test fn vspace::MAP() void = {
	const vspace = test::vspace_init(uapi::INIT_CADDR_VSPACE)!;
	defer test::vspace_finish(&vspace);

	const page = test::memory_alloc(ctype::PAGE)!;
	defer hermes::destroy(page)!;

	let addr = test::mmap(&vspace, page, map_flag::RW)!: *int;
	*addr = 1337;
	assert(*addr == 1337);

	// Cannot map the same page capability twice
	assert(test::mmap(&vspace, page, map_flag::RW) as errno == EBUSY);

	// Cannot map to the same address twice
	const page2 = test::memory_alloc(ctype::PAGE)!;
	defer hermes::destroy(page2)!;
	assert(test::mmap(&vspace, page2, map_flag::R,
		addr: uintptr) as errno == EEXIST);

	// But we can map a copy of the page
	const copy = test::capalloc();
	hermes::copy(copy, page)!;
	defer hermes::destroy(copy)!;

	const addr2 = test::mmap(&vspace, copy, map_flag::R)!: *int;
	assert(*addr2 == 1337);
	*addr = 42;
	assert(*addr2 == 42);
};

@test fn vspace::w_xor_x() void = {
	const vspace = test::vspace_init(uapi::INIT_CADDR_VSPACE)!;
	defer test::vspace_finish(&vspace);

	const page = test::memory_alloc(ctype::PAGE)!;
	defer hermes::destroy(page)!;

	assert(test::mmap(&vspace, page, map_flag::W | map_flag::X)
		as errno == EINVALID);
};

@test fn vspace::REMAP() void = {
	const vspace = test::vspace_init(uapi::INIT_CADDR_VSPACE)!;
	defer test::vspace_finish(&vspace);

	const page = test::memory_alloc(ctype::PAGE)!;
	defer hermes::destroy(page)!;

	// Prepare a page with some data in it
	let addr = test::mmap(&vspace, page, map_flag::W)!: *int;
	*addr = 1337;
	assert(*addr == 1337);
	hermes::page_unmap(page)!;

	// Verify that we can read that data back with map_flag::R
	let addr = test::mmap(&vspace, page, map_flag::R)!: *int;
	assert(*addr == 1337);
	// And remap it with map_flag::W
	hermes::vspace_remap(vspace.cap, page, map_flag::RW)!;
	*addr = 42;
	assert(*addr == 42);
};

@test fn vspace::destroy() void = {
	const cap = test::memory_alloc(ctype::VSPACE)!;
	const vspace = test::vspace_init(cap)!;

	const page = test::memory_alloc(ctype::PAGE)!;
	test::mmap(&vspace, page, map_flag::R)!;

	// Cannot destroy vspace with mappings
	assert(hermes::destroy(cap) as errno == EBUSY);

	hermes::destroy(page)!;
	test::vspace_finish(&vspace);

	// But we can destroy it when it's empty
	hermes::destroy(cap)!;
};
