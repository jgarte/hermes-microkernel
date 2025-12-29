// SPDX-License-Identifier: MPL-2.0
// (c) Hare authors <https://harelang.org>

use hermes;
use log;
use rt;
use time;
use uapi;

type context = struct {
	maxname: size,
};

export @symbol("__test_main") fn main() void = {
	const ntest = (&test_end: uintptr - &test_start: uintptr): size / size(test);
	const tests = test_start[..ntest];

	// Setting the guard bits to zero allows us to address capabilities in
	// nested cspaces by shifting the nested cspace address left by
	// INIT_CSPACE_RADIX bits and bitwise OR'ing the address with the
	// address of the desired capability local to the nested cspace.
	hermes::cspace_set_guard(uapi::INIT_CADDR_CSPACE, 0, 0)!;
	hermes::task_set_guard(uapi::INIT_CADDR_TASK, 0, 0)!;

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

	arch_test_begin();

	let total_time: time::duration = 0;
	for (let test &.. tests) {
		const start_time = time::now();

		const outcome = do_test(&ctx, test);
		const end_time = time::now();
		if (interpret_status(outcome)) {
			nfail += 1;
		} else {
			npass += 1;
		};

		const time_diff = time::diff(start_time, end_time);
		log::printfln(" in {}.{:.4}s",
			time_diff / 1e9, time_diff % 1e9);
		assert(time_diff >= 0);
		total_time += time_diff;
	};

	const elapsed_whole = total_time / time::SECOND;
	const elapsed_fraction = total_time % time::SECOND;
	log::printfln("\n{} tests completed; {} passed, {} failed in {}.{:.4}s",
		ntest, npass, nfail, elapsed_whole, elapsed_fraction);

	const rate = time::get_rate();
	const ticks_per_nano = rate / 1e9;
	for (let cpu .. rt::bootinfo.cpu_info) {
		let stat: uapi::cpu_stat = @undefined;
		hermes::cpu_stat(cpu.id, &stat)!;
		log::printfln("CPU {}\tkern {}.{:.4}s user {}.{:.4}s idle {}.{:.4}s",
			cpu.id,
			stat.kern / rate, 1e9 * stat.kern / rate,
			stat.user / rate, 1e9 * stat.user / rate,
			stat.idle / rate, 1e9 * stat.idle / rate);
	};

	arch_test_end(nfail);
	hermes::task_suspend(uapi::INIT_CADDR_TASK)!;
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
		log::print("PASS");
		return false;
	case status::SKIP =>
		log::print("SKIP");
		return false;
	case status::ABORT =>
		log::print("FAIL");
		log::printf("\n{}:{}:{}: {}",
			*reason.path, reason.line, reason.col,
			reason.msg);
		return true;
	};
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
