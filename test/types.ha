@symbol("__test_array_start") const test_start: [*]test;
@symbol("__test_array_end") const test_end: [*]test;

type test = struct {
	name: str,
	func: *fn() void,
};

// RETURN and ABORT must be 0 and 1 respectively
type status = enum {
	RETURN = 0,
	ABORT = 1,
};

type abort_reason = struct {
	path: nullable *str,
	line: u64,
	col: u64,
	msg: str,
};

