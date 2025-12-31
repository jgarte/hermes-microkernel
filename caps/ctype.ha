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
const res::null_ctable: ctable;
const res::memory_ctable: ctable;
const res::mmio_ctable: ctable;
const res::cspace_ctable: ctable;
const res::vspace_ctable: ctable;
const res::page_ctable: ctable;
const res::task_ctable: ctable;
const res::note_ctable: ctable;
const res::endpoint_ctable: ctable;
const res::reply_ctable: ctable;
