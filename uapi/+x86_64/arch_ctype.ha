// Capability type
export type ctype = enum u8 {
	// Generic
	NULL,
	MEMORY,
	MMIO,
	CSPACE,
	VSPACE,
	TASK,
	PAGE,
	NOTIFICATION,
	ENDPOINT,
	REPLY,

	// Arch-specific
	PDPT,
	PD,
	PT,
	IOCONTROL,
	IOPORT,
	IRQCONTROL,
	IRQ,
};

fn arch_ctype_str(ct: ctype) const str = {
	switch (ct) {
	case ctype::PDPT =>
		return "PDPT";
	case ctype::PD =>
		return "PD";
	case ctype::PT =>
		return "PT";
	case ctype::IOCONTROL =>
		return "IOCONTROL";
	case ctype::IOPORT =>
		return "IOPORT";
	case ctype::IRQCONTROL =>
		return "IRQCONTROL";
	case ctype::IRQ =>
		return "IRQ";
	case =>
		return "<unknown ctype>";
	};
};
