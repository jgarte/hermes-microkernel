use log;
use mmu;
use sync;

// Flags for pending IPIs.
export type ipi = enum u32 {
	NONE,
	TLB_FLUSH,
	TLB_FLUSH_ADDR,
};

// IPI message.
export type ipi_message = struct {
	lock: sync::spinlock,
	kind: ipi,
	union {
		virt: uintptr,
	},
};

fn handle_ipi(ctx: *context) void = {
	let self = getcpu();
	defer self.ipi.kind = ipi::NONE;
	switch (self.ipi.kind) {
	case ipi::NONE =>
		log::printfln("Warning! CPU {} got an invalid IPI", self.id);
	case ipi::TLB_FLUSH =>
		mmu::tlb_flush_local();
	case ipi::TLB_FLUSH_ADDR =>
		mmu::tlb_inval_local(self.ipi.virt);
	};
};
