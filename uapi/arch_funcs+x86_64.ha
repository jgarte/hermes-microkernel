// Functions implemented by I/O control capabilities.
export type iocontrol_func = enum u64 {
	MAP,
};

// Functions implemented by I/O port capabilities.
export type ioport_func = enum u64 {
	IN8,
	IN16,
	IN32,
	OUT8,
	OUT16,
	OUT32,
};
