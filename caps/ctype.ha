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
	case =>
		return arch_ctype_str(ct);
	};
};

// Gets the [[ctype]] for a [[capability]].
export fn get_type(cap: *capability) ctype = {
	return cap.header: ctype;
};

// Returns true if a [[capability]] has a given [[ctype]].
export fn istype(cap: *capability, ct: ctype) bool = {
	return cap.header == ct;
};

// Forward declarations
let res::cspace_ctable: ctable;
let res::vspace_ctable: ctable;
let res::null_ctable: ctable;
