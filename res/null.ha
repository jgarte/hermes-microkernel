use caps;

export type empty = struct {
	caps::capability,
};

export const null_ctable = caps::ctable {
	move = &caps::move_generic,
	copy = &caps::copy_generic,
};

static assert(size(empty) <= size(caps::cslot));
