// SPDX-License-Identifier: MPL-2.0
// (c) Hare authors <https://harelang.org>

use log;
use rt;

type context = struct {
	maxname: size,
};

export @symbol("__test_main") fn main() void = {
	const ntest = (&test_end: uintptr - &test_start: uintptr): size / size(test);
	const tests = test_start[..ntest];

	log::register(&klog);
	log::printfln("Running {} tests:\n", ntest);

	let maxname = 0z;
	for (let test .. tests) {
		if (len(test.name) > maxname) {
			maxname = len(test.name);
		};
	};

	let ctx = context {
		maxname = maxname,
	};
	let npass = 0z;
	let nfail = 0z;

	// TODO: Record test timing info
	for (let test &.. tests) {
		const outcome = do_test(&ctx, test);
		if (interpret_status(outcome)) {
			npass += 1;
		} else {
			nfail += 1;
		};
		log::println();
	};

	log::printfln("\n{} tests completed; {} passed, {} failed",
		ntest, npass, nfail);
};

let jmp_buf = rt::jmp_buf { ... };
let jmp: nullable *rt::jmp_buf = null;
let reason: abort_reason = @undefined;
let default_abort: *rt::abort_handler = @undefined;

fn do_test(ctx: *context, test: *test) status = {
	log::print(test.name);
	dots(ctx.maxname - len(test.name) + 3);

	default_abort = rt::onabort(&onabort);
	defer rt::onabort(default_abort);

	defer jmp = null;
	const n = rt::setjmp(&jmp_buf): status;
	if (n == status::RETURN) {
		jmp = &jmp_buf;
		test.func();
	};

	return n;
};

// returns true if test failed, false if it passed or was skipped
fn interpret_status(status: status) bool = {
	switch (status) {
	case status::RETURN =>
		styled_print(92, "PASS");
		return false;
	case status::ABORT =>
		styled_print(91, "FAIL");
		log::printf("\n{}:{}:{}: {}",
			*reason.path, reason.line, reason.col,
			reason.msg);
		return true;
	};
};

fn styled_print(color: int, result: log::formattable) void = {
	log::printf("\x1b[{}m" "{}" "\x1b[m", color, result);
};

fn dots(n: size) void = {
	for (let i = 0z; i < n; i += 1) {
		log::print(".");
	};
};

fn onabort(
	path: *str,
	line: u64,
	col: u64,
	msg: str,
) never = {
	match (jmp) {
	case let j: *rt::jmp_buf =>
		reason = abort_reason {
			path = path,
			line = line,
			col = col,
			msg = msg,
		};
		rt::longjmp(j, status::ABORT);
	case null =>
		default_abort(path, line, col, msg);
	};
};
