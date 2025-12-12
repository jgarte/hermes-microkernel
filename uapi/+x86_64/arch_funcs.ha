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

// Functions implemented by PDPT capabilities.
export type pdpt_func = enum u64 {
	UNMAP,
	GET_PHYS,
};

// Functions implemented by PD capabilities.
export type pd_func = enum u64 {
	UNMAP,
	GET_PHYS,
};

// Functions implemented by PT capabilities.
export type pt_func = enum u64 {
	UNMAP,
	GET_PHYS,
};
