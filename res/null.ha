use caps;

export type empty = struct {
	caps::capability,
};

static assert(size(empty) <= size(caps::cslot));
