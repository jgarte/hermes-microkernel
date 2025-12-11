// Functions implemented by memory capabilities.
export type memory_func = enum u64 {
	ALLOC = 1,
};

// Functions implemented by cspace capabilities.
export type cspace_func = enum u64 {
	SET_GUARD = 1,
	COPY,
	MOVE,
	DESTROY,
};
