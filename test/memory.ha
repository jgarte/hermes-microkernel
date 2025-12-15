use errors::{errno, ENOMEM};
use hermes;
use rt;
use uapi;
use uapi::{ctype};

def MAX_POOLS = 256;

let _pools: [MAX_POOLS]uapi::caddr = [@undefined...];
let pools = _pools[..0];

@init fn init() void = {
	let addr = rt::bootinfo.memory.start;
	for (let area .. rt::bootinfo.memory_info) {
		if (len(pools) >= MAX_POOLS) {
			break;
		};
		static append(pools, addr)!;
		addr += 1;
	};
};

// Allocates a kernel object from the pool of available memory capabilities.
export fn memory_alloc(
	otype: ctype,
	osize: size = 0z,
	caddr: uapi::caddr = 0,
) (uapi::caddr | errno) = {
	if (caddr == 0) {
		caddr = capalloc();
	};

	for (let pool .. pools) {
		match (hermes::memory_alloc(pool, caddr, otype, osize)) {
		case let nfree: uint =>
			return caddr;
		case let err: errno =>
			if (err == ENOMEM) {
				// Required allocation exceeds free space, try
				// next capability.
				continue;
			};
			return err;
		};
	};

	return ENOMEM;
};
