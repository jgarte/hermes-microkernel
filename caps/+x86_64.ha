use uapi;

// Size of a cslot, in bytes.
export def CSLOT_SIZE: size = 64;

const ctables: [_]*ctable = [
	&res::null_ctable,	// NULL
	&res::null_ctable,	// MEMORY
	&res::cspace_ctable,	// CSPACE
	&res::vspace_ctable,	// VSPACE
	&res::null_ctable,	// TASK
	&res::null_ctable,	// PAGE
	&res::null_ctable,	// PDPT
	&res::null_ctable,	// PD
	&res::null_ctable,	// PT
	&res::iocontrol_ctable,	// IOCONTROL
	&res::ioport_ctable,	// IOPORT
];

let res::iocontrol_ctable: ctable;
let res::ioport_ctable: ctable;
