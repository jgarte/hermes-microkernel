use bytes;
use format::elf;

export type loader = struct {
	header: *elf::header64,
	image: []u8,
};

// Initializes the program loader.
export fn init(image: []u8) loader = {
	let header = &image[0]: *elf::header64;
	sanity_check(header);
	let ld = loader {
		header = header,
		image = image,
	};
	return ld;
};

fn sanity_check(header: *elf::header64) void = {
	if (!bytes::equal(header.e_ident[..len(elf::MAGIC)], elf::MAGIC)) {
		abort("loader: invalid ELF file (bad magic)");
	};
	if (header.e_type != elf::elf_type::EXEC) {
		abort("loader: not an executable");
	};
	if (header.e_machine != elf::TARGET_MACHINE) {
		abort("loader: binary for wrong target");
	};
};
