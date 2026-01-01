use arch::x86_64;
use arch::x86_64::{PAGESIZE, UPAGESIZE};
use boot;
use mb;

@symbol("_loader_code_start") let loader_code_start: [*]u8;
@symbol("_loader_code_end") let loader_code_end: [*]u8;
@symbol("_loader_data_start") let loader_data_start: [*]u8;
@symbol("_loader_data_end") let loader_data_end: [*]u8;
@symbol("_loader_data_runtime_start") let loader_data_runtime_start: [*]u8;
@symbol("_loader_data_runtime_end") let loader_data_runtime_end: [*]u8;

def STATIC_MAREA: size = 256;

// STATIC_MAREA times two is used to ensure we have room to subdivide these
// memory areas
let mmap_static: [STATIC_MAREA * 2]boot::marea = [
	boot::marea { ... }...
];

let mmap: []boot::marea = [];

fn mmap_init(mb: *mb::multiboot) void = {
	assert(mb.flags & mb::INFO_MEM_MAP != 0);

	mmap = mmap_static[..0];

	let nmmap = mb.mmap_length / size(mb::mmap_entry);
	if (nmmap >= STATIC_MAREA) {
		nmmap = STATIC_MAREA;
	};

	const entries = mb.mmap_addr: uintptr: *[*]mb::mmap_entry;
	const entries = entries[..nmmap];
	for (const entry &.. entries) {
		// TODO: This is not strictly speaking required by multiboot
		assert(entry.sz == size(mb::mmap_entry) - size(u32));

		const mtype = switch (entry.typ) {
		case mb::mem_type::AVAILABLE =>
			yield boot::mtype::CONVENTIONAL;
		case mb::mem_type::ACPI_RECLAIMABLE =>
			yield boot::mtype::ACPI_RECLAIM;
		case mb::mem_type::NVS  =>
			yield boot::mtype::ACPI_NVS;
		case => continue;
		};

		// Discard entries with physical addresses outside of our
		// identity map (64 GiB); TODO: support more memory
		if (entry.addr + entry.length >= 0x1000000000) {
			continue;
		};

		static append(mmap, boot::marea {
			phys = entry.addr: uintptr,
			pages = (entry.length: size / x86_64::PAGESIZE): uint,
			mtype = mtype,
		})!;
	};

	mmap_reclassify(
		&loader_code_start: uintptr,
		&loader_code_end: uintptr,
		boot::mtype::LOADER_CODE,
	);
	mmap_reclassify(
		&loader_data_start: uintptr,
		&loader_data_end: uintptr,
		boot::mtype::LOADER_DATA_RECLAIM,
	);
	mmap_reclassify(
		&loader_data_runtime_start: uintptr,
		&loader_data_runtime_end: uintptr,
		boot::mtype::LOADER_DATA_RUNTIME,
	);

	const mods = mb.mods_addr: uintptr: *[*]mb::module;
	const mods = mods[..mb.mods_count];
	for (let i = 0z; i < len(mods); i += 1) {
		const mod = &mods[i];
		mmap_reclassify(
			mod.start: uintptr,
			mod.end: uintptr,
			boot::mtype::LOADER_DATA_RECLAIM,
		);
	};
};

// Reclassifies the given memory range in the memory map.
fn mmap_reclassify(start: uintptr, end: uintptr, kind: boot::mtype) void = {
	// Align on page boundary
	if (start % x86_64::UPAGESIZE != 0) {
		start &= ~0xFFF;
	};
	if (end % x86_64::UPAGESIZE != 0) {
		end &= ~0xFFF;
		end += x86_64::UPAGESIZE;
	};

	const npage = ((end - start) / UPAGESIZE): uint;
	for (let i = 0z; i < len(mmap); i += 1) {
		const entry = mmap[i];
		const rstart = entry.phys;
		const rend = entry.phys + (entry.pages * PAGESIZE): uintptr;
		if (start >= rend || end <= rstart) {
			// Memory regions do not overlap
			continue;
		};

		static delete(mmap[i]);

		if (rstart < start) {
			static insert(mmap[i], boot::marea {
				phys = rstart,
				pages = ((start - rstart) / UPAGESIZE): uint,
				mtype = entry.mtype,
			})!;
			i += 1;
		};

		static insert(mmap[i], boot::marea {
			phys = start,
			pages = npage,
			mtype = kind,
		})!;
		i += 1;

		if (rend > end) {
			static insert(mmap[i], boot::marea {
				phys = end,
				pages = ((rend - end) / UPAGESIZE): uint,
				mtype = entry.mtype,
			})!;
			i += 1;
		};

		break;
	};
};
