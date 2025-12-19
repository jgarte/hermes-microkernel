use arch::x86_64;
use mmu;

fn isaddrmapped(addr: *opaque) bool = {
	const pml4 = x86_64::rdcr3();
	match (mmu::getpte(pml4, addr: uintptr)) {
	case let pte: *x86_64::pte =>
		return *pte & x86_64::pte::P != 0;
	case null =>
		return false;
	};
};
