use caps;
use errors::{errno, EWRONGTYPE};
use log;
use sync;
use types;
use uapi::{ctype};

export type mmio = struct {
	caps::capability,
	phys: uintptr,
	pages: size,
	watermark: size,
	link: types::list,
};

static assert(size(mmio) <= size(caps::cslot));

let mmio_list = types::list { ... };
let mmio_lock = sync::SPINLOCK_INIT;

// Initializes an [[mmio]] capability for a given physical address.
export fn mmio_init_from_phys(
	cslot: *caps::cslot,
	phys: uintptr,
	pages: size,
) *caps::capability = {
	let cslot = cslot: *mmio;
	*cslot = mmio {
		header = ctype::MMIO,
		phys = phys,
		pages = pages,
		watermark = 0,
		link = types::list { ... },
	};

	sync::acquire(&mmio_lock);
	mmio_link(&mmio_list, cslot);
	sync::release(&mmio_lock);

	return cslot;
};

fn mmio_open(cap: *caps::capability) (*mmio | errno) = {
	if (!caps::istype(cap, ctype::MMIO)) {
		return EWRONGTYPE;
	};
	return cap: *mmio;
};

// Links an [[mmio]] capability to a [[types::list]].
fn mmio_link(list: *types::list, item: *mmio) void = {
	let link = &item.link;
	assert(link.prev == null && link.next == null,
		"res::mmio_link: attempted to double link");

	match (list.head) {
	case let next: *types::list =>
		assert(next.prev == null);
		link.next = next;
		next.prev = link;
		list.head = link;
	case null =>
		list.head = link;
		list.tail = link;
	};
};

// Unlinks an [[mmio]] from a [[types::list]].
fn mmio_unlink(list: *types::list, item: *mmio) void = {
	let link = &item.link;
	match (link.prev) {
	case let prev: *types::list =>
		prev.next = link.next;
	case null =>
		list.head = link.next;
	};

	match (link.next) {
	case let next: *types::list =>
		next.prev = link.prev;
	case null =>
		list.tail = link.prev;
	};

	link.prev = null;
	link.next = null;
};
