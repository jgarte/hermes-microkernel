use uapi;

// Size of a cslot, in bytes.
export def CSLOT_SIZE: size = 64;

const ctables: [_]*ctable = [
	// Generic:
	&res::null_ctable,		// NULL
	&res::memory_ctable,		// MEMORY
	&res::null_ctable,		// MMIO (TODO)
	&res::cspace_ctable,		// CSPACE
	&res::vspace_ctable,		// VSPACE
	&res::task_ctable,		// TASK
	&res::page_ctable,		// PAGE
	&res::note_ctable,		// NOTIFICATION
	&res::endpoint_ctable,		// ENDPOINT
	&res::reply_ctable,		// REPLY

	// Arch-specific:
	&res::pdpt_ctable,		// PDPT
	&res::pd_ctable,		// PD
	&res::pt_ctable,		// PT
	&res::iocontrol_ctable,		// IOCONTROL
	&res::ioport_ctable,		// IOPORT
	&res::irqcontrol_ctable,	// IRQCONTROL
	&res::irq_ctable,		// IRQ
];

const res::iocontrol_ctable: ctable;
const res::ioport_ctable: ctable;
const res::pdpt_ctable: ctable;
const res::pd_ctable: ctable;
const res::pt_ctable: ctable;
const res::irqcontrol_ctable: ctable;
const res::irq_ctable: ctable;
