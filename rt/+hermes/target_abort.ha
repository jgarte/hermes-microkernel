fn arch::target_abort(path: *str, line: u64, col: u64, msg: str) never;

fn target_abort(
	path: *str,
	line: u64,
	col: u64,
	msg: str,
) never = {
	arch::target_abort(path, line, col, msg);
};
