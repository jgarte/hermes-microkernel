// Functions implemented by memory capabilities.
export type memory_func = enum u8 {
	ALLOC,
};

// Functions implemented by cspace capabilities.
export type cspace_func = enum u8 {
	SET_GUARD,
	COPY,
	MOVE,
	DESTROY,
};
