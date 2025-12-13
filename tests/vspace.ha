use errors::{errno, EL1PT, EL2PT, EL3PT, EBUSY, EINVALID};
use hermes;
use uapi;
use uapi::{ctype, map_flag};

// Stores capabilities for intermediate page tables to map up to 4096 pages.
export type tables = struct {
	brk: uintptr,
	l1pt: uapi::caddr,
	l2pt: uapi::caddr,
	l3pt: uapi::caddr,
};

// Initializes a set of page [[tables]].
export fn tables_init() tables = {
	return tables {
		brk = INIT_BRK,
		...
	};
};

// Destroys capabilities associated with [[tables]].
export fn tables_finish(tables: *tables) void = {
	if (tables.l1pt != 0) {
		hermes::destroy(tables.l1pt)!;
	};
	if (tables.l2pt != 0) {
		hermes::destroy(tables.l2pt)!;
	};
	if (tables.l3pt != 0) {
		hermes::destroy(tables.l3pt)!;
	};
};

// Maps a page into a vspace.
export fn mmap(
	vspace: uapi::caddr,
	tables: *tables,
	page: uapi::caddr,
	flags: map_flag,
) (*opaque | errno) = {
	const vaddr = tables.brk;
	for (true) {
		const err = match (hermes::vspace_map(vspace, vaddr, page, flags)) {
		case void =>
			tables.brk += uapi::PAGESIZE;
			return vaddr: *opaque;
		case let err: errno =>
			yield err;
		};

		let (ctype, addr) = switch (err) {
		case EL1PT =>
			yield (uapi::page_table_types[0], &tables.l1pt);
		case EL2PT =>
			yield (uapi::page_table_types[1], &tables.l2pt);
		case EL3PT =>
			yield (uapi::page_table_types[2], &tables.l3pt);
		case =>
			return err;
		};

		// TODO: We probably need to store these capabilities somewhere
		// so that we can empty out/unmap vspaces and test deletion
		const table = memory_alloc(ctype)?;
		hermes::vspace_map(vspace, vaddr, table)?;
		*addr = table;
	};
};

@test fn vspace::MAP() void = {
	const vspace = uapi::INIT_CADDR_VSPACE;
	let tables = tables_init();
	defer tables_finish(&tables);

	const page = memory_alloc(ctype::PAGE)!;
	defer hermes::destroy(page)!;

	let addr = mmap(vspace, &tables, page, map_flag::RW)!: *int;
	*addr = 1337;
	assert(*addr == 1337);

	// Cannot map the same page capability twice
	assert(hermes::vspace_map(vspace, addr: uintptr, page, map_flag::RW)
		as errno == EBUSY);

	// But we can map a copy of the page
	const copy = capalloc();
	hermes::copy(copy, page)!;
	defer hermes::destroy(copy)!;

	const addr = mmap(vspace, &tables, copy, map_flag::R)!: *int;
	assert(*addr == 1337);
};

@test fn vspace::w_xor_x() void = {
	const vspace = uapi::INIT_CADDR_VSPACE;
	let tables = tables_init();
	defer tables_finish(&tables);

	const page = memory_alloc(ctype::PAGE)!;
	defer hermes::destroy(page)!;

	assert(mmap(vspace, &tables, page, map_flag::W | map_flag::X)
		as errno == EINVALID);
};

@test fn vspace::REMAP() void = {
	const vspace = uapi::INIT_CADDR_VSPACE;
	let tables = tables_init();
	defer tables_finish(&tables);

	const page = memory_alloc(ctype::PAGE)!;
	defer hermes::destroy(page)!;

	// Prepare a page with some data in it
	let addr = mmap(vspace, &tables, page, map_flag::W)!: *int;
	*addr = 1337;
	assert(*addr == 1337);
	hermes::page_unmap(page)!;

	// Verify that we can read that data back with map_flag::R
	let addr = mmap(vspace, &tables, page, map_flag::R)!: *int;
	assert(*addr == 1337);
	// And remap it with map_flag::W
	hermes::vspace_remap(vspace, page, map_flag::RW)!;
	*addr = 42;
	assert(*addr == 42);
};

@test fn vspace::destroy() void = {
	const vspace = memory_alloc(ctype::VSPACE)!;
	let tables = tables_init();

	const page = memory_alloc(ctype::PAGE)!;
	mmap(vspace, &tables, page, map_flag::R)!;

	// Cannot destroy vspace with mappings
	assert(hermes::destroy(vspace) as errno == EBUSY);

	hermes::destroy(page)!;
	tables_finish(&tables);

	// But we can destroy it when it's empty
	hermes::destroy(vspace)!;
};
