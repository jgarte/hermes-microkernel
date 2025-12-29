// Arch-specific interperetation of error code for test/fault.ha
fn arch_assert_pf(err: u64) void = {
	// Expected fault is a (w)rite in (u)serspace, other bits unset
	assert(err == 6);
};
