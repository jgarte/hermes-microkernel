fn mfence() void;

export fn membar(mo: memorder = memorder::SEQ_CST) void = {
	switch (mo) {
	case memorder::SEQ_CST =>
		mfence();
	// according to https://www.cl.cam.ac.uk/~pes20/cpp/cpp0xmappings.html
	// all other fences are no-op on x86-64
	case =>
		void;
	};
};
