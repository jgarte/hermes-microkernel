// Size of a cslot, in bytes.
export def CSLOT_SIZE: size = 64;

export type ctype = enum u8 {
	// Generic
	NULL,
	MEMORY,
	CSPACE,
	VSPACE,
	TASK,

	// Arch-specific
	PDPT,
	PD,
	PT,
	PAGE,
};

fn arch_ctype_str(ct: ctype) const str = {
	switch (ct) {
	case ctype::PDPT =>
		return "PDPT";
	case ctype::PD =>
		return "PD";
	case ctype::PT =>
		return "PT";
	case ctype::PAGE =>
		return "Page";
	case =>
		return "<unknown ctype>";
	};
};
