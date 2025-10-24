use errors::{errno, EBUSY, ENOTSUP};

export type ctable = struct {
	copy: nullable *copyfn,
	move: nullable *movefn,
};

// Copies a capability into the specified [[cslot]].
export type copyfn = fn(dest: *cslot, src: const *capability) void;

// Copies a capability from one [[cslot]] to another.
export fn copy(dest: *cslot, src: *capability) (void | errno) = {
	if (!istype(dest, ctype::NULL)) {
		return EBUSY;
	};
	const ct = get_type(src);
	const impl = ctables[ct];
	match (impl.copy) {
	case let func: *copyfn =>
		return func(dest, src);
	case null =>
		return ENOTSUP;
	};
};

// Moves a capability from one [[cslot]] to another, destroying the original.
export type movefn = fn(dest: *cslot, src: *cslot) void;

// Moves a capability from one [[cslot]] to another, destroying the original.
export fn move(dest: *cslot, src: *cslot) (void | errno) = {
	if (!istype(dest, ctype::NULL)) {
		return EBUSY;
	};
	const ct = get_type(src);
	const impl = ctables[ct];
	match (impl.move) {
	case let func: *movefn =>
		return func(dest, src);
	case null =>
		return ENOTSUP;
	};
};

// Destroys a capability slot and releases any references to kernel resources it
// holds.
export fn destroy(slot: *cslot) void = {
	abort(); // TODO
};

// Generic implementation of [[movefn]] for capabilities that are movable with a
// trivial memory copy.
export fn move_generic(dest: *cslot, src: *cslot) void = {
	*dest = *src;
	src.header = ctype::NULL;
};

// Generic implementation of [[copyfn]] for capabilities that can be copied with
// a trivial memory copy.
export fn copy_generic(dest: *cslot, src: const *capability) void = {
	const slot = src: *cslot;
	*dest = *slot;
};
