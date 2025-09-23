use format::elf;

type elf_iterator = struct {
	phdrs: *[*]elf::phdr64,
	phnum: uint,
	next: uint,
};

fn iter_loadable(image: *elf::header64) elf_iterator = {
	let phdrs = (image: uintptr + image.e_phoff: uintptr): *[*]elf::phdr64;
	return elf_iterator {
		phdrs = phdrs,
		phnum = image.e_phnum,
		next = 0,
	};
};

fn loadable_next(iter: *elf_iterator) (*elf::phdr64 | done) = {
	for (iter.next < iter.phnum; iter.next += 1) {
		const ph = &iter.phdrs[iter.next];
		if (ph.p_type != elf::pt::LOAD) {
			continue;
		};
		iter.next += 1;
		return ph;
	};
	return done;
};
