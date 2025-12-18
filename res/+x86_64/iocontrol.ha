use bytes;
use caps;
use errors::{errno, EBUSY, EEXIST};
use mmu;
use sync;
use uapi::{ctype};

def PLATFORM_PORTS = 0x10000;

export type iocontrol = struct {
	caps::capability,
};

static assert(size(iocontrol) <= size(caps::cslot));

export type ioport_bitmap = [PLATFORM_PORTS / 8]u8;

let ioports_lock = sync::SPINLOCK_INIT;
let ioports: *ioport_bitmap = @undefined;

def IOPORT_BITMAP_PAGES: uint = (size(ioport_bitmap) / mmu::PAGESIZE): uint;
static assert(size(ioport_bitmap) % mmu::PAGESIZE == 0);

// Initializes an I/O control capability. Note that this is only ever used
// during system initialization, and that the I/O port bitmap is global.
export fn iocontrol_init(
	cslot: *caps::cslot,
	mem: *caps::capability,
) (*caps::capability | errno) = {
	const phys = memory_alloc(mem, IOPORT_BITMAP_PAGES)?;
	ioports = mmu::phys_tokernel(phys): *ioport_bitmap;
	bytes::zero(ioports);

	let cslot = cslot: *iocontrol;
	*cslot = iocontrol {
		header = ctype::IOCONTROL,
	};

	return cslot;
};

// Maps an I/O port and initializes an I/O port capability.
export fn iocontrol_map(
	ioctl: *caps::capability,
	ioport: *caps::cslot,
	min: u16,
	max: u16,
) (void | errno) = {
	if (!caps::istype(ioport, ctype::NULL)) {
		return EEXIST;
	};

	let ioctl = ioctl: *iocontrol;
	sync::acquire(&ioports_lock, "iocontrol_map: ioports_lock");
	defer sync::release(&ioports_lock);

	for (let port: u32 = min; port <= max; port += 1) {
		const i = port / 8;
		const b = (port % 8): u8;
		if (ioports[i] & 1 << b != 0) {
			return EBUSY;
		};
	};

	for (let port: u32 = min; port <= max; port += 1) {
		const i = port / 8;
		const b = (port % 8): u8;
		ioports[i] |= 1 << b;
	};

	ioport_init(ioport, min, max);
};

// Unmaps I/O ports.
export fn iocontrol_unmap(
	min: u16,
	max: u16,
) void = {
	sync::acquire(&ioports_lock, "iocontrol_unmap: ioports_lock");
	defer sync::release(&ioports_lock);

	for (let port: u32 = min; port <= max; port += 1) {
		const i = port / 8;
		const b = (port % 8): u8;
		assert(ioports[i] & (1 << b) != 0);
		ioports[i] &= ~(1 << b);
	};
};

// I/O control ctable implementation
export const iocontrol_ctable = caps::ctable {
	copy = &caps::copy_generic,
	move = &caps::move_generic,
	destroy = null,
};
