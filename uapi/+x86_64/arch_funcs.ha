// Functions implemented by I/O control capabilities.
export type iocontrol_func = enum u64 {
	MAP = 1,
};

// Functions implemented by I/O port capabilities.
export type ioport_func = enum u64 {
	IN8 = 1,
	IN16,
	IN32,
	OUT8,
	OUT16,
	OUT32,
};

// Functions implemented by IRQ control capabilities.
export type irqcontrol_func = enum u64 {
	ISSUE_IRQ = 1,
	ISSUE_IOAPIC,
	ISSUE_MSI,
};

// Functions implemented by IRQ capabilities.
export type irq_func = enum u64 {
	CONFIGURE = 1,
	ACK,
};

// Functions implemented by PDPT capabilities.
export type pdpt_func = enum u64 {
	UNMAP = 1,
	GET_PHYS,
};

// Functions implemented by PD capabilities.
export type pd_func = enum u64 {
	UNMAP = 1,
	GET_PHYS,
};

// Functions implemented by PT capabilities.
export type pt_func = enum u64 {
	UNMAP = 1,
	GET_PHYS,
};
