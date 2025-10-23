// Size of a cslot, in bytes.
export def CSLOT_SIZE: size = 64;

export type ctype = enum u8 {
	// Generic
	NULL,
	MEMORY,
	CSPACE,
	VSPACE,
	TASK,
	PAGE,

	// Arch-specific
	PDPT,
	PD,
	PT,
};

fn arch_ctype_str(ct: ctype) const str = {
	switch (ct) {
	case ctype::PDPT =>
		return "PDPT";
	case ctype::PD =>
		return "PD";
	case ctype::PT =>
		return "PT";
	case =>
		return "<unknown ctype>";
	};
};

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
];
