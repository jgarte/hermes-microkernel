def MAX_VA_REG = 6;

export type va_list = struct {
	gp_off: uint,
	fp_off: uint,
	overflow_arg: *[*]u64,
	reg_save: *[*]u64,
};

// Returns a slice of the remaining unprocessed general purpose registers in
// this valist.
export fn va_list_gps(ap: *va_list) []u64 = {
	const off = ap.gp_off / size(u64);
	return ap.reg_save[off..6];
};
