use rt;
use strings;

@test fn bootinfo() void = {
	const bi = rt::bootinfo;
	assert(len(bi.module_info) == 1, "Expected one boot module");
	const data = strings::fromascii(bi.module_info[0].data)!;
	assert(data == "Hello world\n");
};
