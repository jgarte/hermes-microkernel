// Converts a [[ctype]] into a user-friendly string.
export fn ctype_str(ct: ctype) const str = {
	switch (ct) {
	case ctype::NULL =>
		return "NULL";
	case ctype::MEMORY =>
		return "MEMORY";
	case ctype::CSPACE =>
		return "CSPACE";
	case ctype::VSPACE =>
		return "VSPACE";
	case ctype::TASK =>
		return "TASK";
	case ctype::PAGE =>
		return "PAGE";
	case ctype::NOTIFICATION =>
		return "NOTIFICATION";
	case ctype::ENDPOINT =>
		return "ENDPOINT";
	case =>
		return arch_ctype_str(ct);
	};
};

