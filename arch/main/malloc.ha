use boot;
use boot::{mtype};
use mmu;

// Allocates and memory-maps pages of conventional memory directly from the boot
// context memory map.
fn earlyalloc(ctx: *boot::context, length: size) uintptr = {
	assert(length % mmu::PAGESIZE == 0);
	const npage = length / mmu::PAGESIZE;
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
		return mmu::kernel_mmap(phys, length);
	};

	abort("earlyalloc: out of memory");
};
