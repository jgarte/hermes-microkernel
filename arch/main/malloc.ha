use arch;
use boot;
use boot::{mtype};

// Allocates and memory-maps pages of conventional memory directly from the boot
// context memory map.
fn earlyalloc(ctx: *boot::context, length: size) uintptr = {
	assert(length % arch::PAGESIZE == 0);
	const npage = length / arch::PAGESIZE;
	for (let area &.. ctx.mmap) {
		if (area.mtype != mtype::CONVENTIONAL) {
			continue;
		};
		if (area.pages < npage) {
			continue;
		};
		if (area.phys == 0) {
			continue;
		};
		const phys = area.phys;
		area.phys += length: uintptr;
		area.pages -= npage: uint;
		return arch::kernel_mmap(phys, length);
	};

	abort("earlyalloc: out of memory");
};
