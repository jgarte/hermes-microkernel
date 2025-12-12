use errors::{errno, EL1PT, EL2PT, EL3PT};
use hermes;
use uapi;
use uapi::{ctype, map_flag};
use log;

let brk: uintptr = INIT_BRK;

export fn mmap(
	vspace: uapi::caddr,
	vaddr: uintptr,
	object: uapi::caddr,
	flags: map_flag,
) (*opaque | errno) = {
	for (true) {
		const err = match (hermes::vspace_map(vspace, vaddr, object, flags)) {
		case void =>
			return vaddr: *opaque;
		case let err: errno =>
			yield err;
		};

		const need = switch (err) {
		case EL1PT =>
			yield uapi::page_table_types[0];
		case EL2PT =>
			yield uapi::page_table_types[1];
		case EL3PT =>
			yield uapi::page_table_types[2];
		case =>
			log::println(err: uint);
			return err;
		};

		// TODO: We probably need to store these capabilities somewhere
		// so that we can empty out/unmap vspaces and test deletion
		const table = memory_alloc(need)?;
		hermes::vspace_map(vspace, vaddr, table)?;
	};
};

@test fn vspace::MAP() void = {
	const page = memory_alloc(ctype::PAGE)!;
	defer hermes::destroy(page)!;

	let addr = mmap(uapi::INIT_CADDR_VSPACE, brk, page, map_flag::W)!: *int;
	*addr = 1337;
	assert(*addr == 1337);
};
