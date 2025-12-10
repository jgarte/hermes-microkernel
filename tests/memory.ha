use rt;

@test fn memory::ALLOC() void = {
	rt::sys_call(rt::bootinfo.memory.start | 1u64 << 32, 0, 1234);
};
