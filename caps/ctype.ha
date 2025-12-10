use uapi;

// Gets the [[uapi::ctype]] for a [[capability]].
export fn get_type(cap: *capability) uapi::ctype = {
	return cap.header: uapi::ctype;
};

// Returns true if a [[capability]] has a given [[uapi::ctype]].
export fn istype(cap: *capability, ct: uapi::ctype) bool = {
	return cap.header == ct;
};

// Forward declarations
let res::cspace_ctable: ctable;
let res::vspace_ctable: ctable;
let res::null_ctable: ctable;
