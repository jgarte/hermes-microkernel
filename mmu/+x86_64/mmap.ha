use arch::x86_64::{pte};

let kernel_brk: uintptr = 0;
def KERNEL_GUARD: uintptr = UPAGESIZE * 2;

// Maps a range of physical addresses in the kernel's address space, returning a
// virtual address. These mappings are permanent and cannot be reclaimed.
export fn kernel_mmap(
	phys: uintptr,
	length: size,
	mmio: bool = false,
) uintptr = {
	let flags = pte::P | pte::G | pte::W;
	if (mmio) {
		flags |= pte::PCD | pte::PWT;
	};

	const vaddr = kernel_brk;
	for (let n = 0z; n < length; n += PAGESIZE) {
		let ent = match (getpte(kernel_pml4_phys, kernel_brk)) {
		case let e: *pte =>
			yield e;
		case null =>
			abort("kernel_map: kernel address space exhausted");
		};
		*ent = flags | phys;
		phys += UPAGESIZE;
		kernel_brk += UPAGESIZE;
	};
	kernel_brk += KERNEL_GUARD;
	return vaddr;
};
