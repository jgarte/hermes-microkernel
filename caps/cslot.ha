// A capability header.
export type header = u8;

// A capability type. Capability types should subtype this type and add a static
// assertion that its size is less than or equal to size([[cslot]]).
export type capability = struct {
	header: header,
};

// A capability slot, padded to [[CSLOT_SIZE]].
export type cslot = struct {
	capability,
	_: [CSLOT_SIZE - size(capability)]u8,
};

static assert(size(cslot) == CSLOT_SIZE);
