use rt;

export fn skip() void = {
	match (jmp) {
	case let j: *rt::jmp_buf =>
		rt::longjmp(j, status::SKIP);
	case =>
		abort();
	};
};
