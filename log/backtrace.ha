use debug;

def MAX_FRAMES_TOP: size = 16z;
def MAX_FRAMES_BOTTOM: size = 16z;
def MAX_FRAMES: size = MAX_FRAMES_TOP + MAX_FRAMES_BOTTOM;

// Prints a backtrace for a given stack frame.
export fn print_backtrace(fp: debug::stackframe) void = {
	println("\nBacktrace:");

	let orig = fp;
	let nframe = 1z;
	for (nframe < MAX_FRAMES; nframe += 1) {
		match (debug::next(fp)) {
		case let next: debug::stackframe =>
			fp = next;
		case done => break;
		};
	};
	fp = orig;

	static let seen: [MAX_FRAMES]uintptr = [0: uintptr...];
	let seen = seen[..0];

	for (let i = 0z; i < nframe; i += 1) {
		if (i < MAX_FRAMES_TOP || i > nframe - MAX_FRAMES_BOTTOM) {
			printfln("\t{:x}", debug::frame_pc(fp));
		};
		if (i == MAX_FRAMES_TOP && nframe > MAX_FRAMES) {
			printfln("\t({} additional frames omitted)",
				nframe - MAX_FRAMES);
		};

		match (debug::next(fp)) {
		case let next: debug::stackframe =>
			fp = next;
		case done =>
			break;
		};
	};
};
