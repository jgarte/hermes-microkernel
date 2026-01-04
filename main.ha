use arch;
use arch::main; // link
use boot;
use boot::{mtype};
use caps;
use loader;
use log;
use res;
use mmu;
use sched;
use syscall;
use time;
use types;
use uapi;
use uapi::{map_flag};

export fn kmain(ctx: *boot::context) never = {
	if (len(ctx.mods) < 1) {
		abort("No boot modules, cannot bootstrap init");
	};

	// Set aside a cslot for the bootstrap memory area
	let memory_cslot = caps::cslot { ... };
	const (mem_index, mem) = get_bootstrap_memory(ctx, &memory_cslot);

	const image = mmu::phys_tokernel(ctx.mods[0].phys): *[*]u8;
	const image = image[..ctx.mods[0].length];
	const ld = loader::init(ctx, image, mem)!;
	loader::load(&ld, image)!;

	const nmod = len(ctx.mods) - 1;
	let bootinfo = &ld.bootinfo;
	let mod_descs = loader::bootinfo_alloc(&ld,
		size(uapi::module_desc) * nmod): *[*]uapi::module_desc;
	bootinfo.module_info = mod_descs[..nmod][..0];
	let mod_descs = &bootinfo.module_info;
	load_modules(&ld, ctx, mod_descs);

	// Reclaim loader memory
	const mod = &ctx.mods[0];
	for (let area &.. ctx.mmap) {
		if (area.mtype != mtype::LOADER_DATA_RECLAIM) {
			continue;
		};
		area.mtype = mtype::CONVENTIONAL;
	};

	// Determine required number of memory capabilities
	let nmem = 0u;
	for (let i = 0u; i < len(ctx.mmap); i += 1) {
		const area = &ctx.mmap[i];
		if (!mem_is_user_conventional(area)) {
			continue;
		};
		nmem += 1;
	};

	// Install memory capabilities & descriptors
	let mem_descs = loader::bootinfo_alloc(&ld,
		size(uapi::memory_desc) * nmem): *[*]uapi::memory_desc;
	bootinfo.memory_info = mem_descs[..nmem][..0];
	let mem_descs = &bootinfo.memory_info;

	loader::cap_range_begin(&ld, &bootinfo.memory);

	for (let i = 0u; i < len(ctx.mmap); i += 1) {
		const area = &ctx.mmap[i];
		if (!mem_is_user_conventional(area)) {
			continue;
		};

		static append(mem_descs, uapi::memory_desc {
			phys = area.phys,
			pages = area.pages,
		})!;

		let (_, cslot) = loader::cap_alloc(&ld);
		if (i == mem_index) {
			caps::move(cslot, &memory_cslot)!;
			continue;
		};
		res::memory_init_from_phys(cslot, area.phys, area.pages);
	};

	loader::cap_range_end(&ld);

	loader::mmio_init(&ld, ctx);

	bootinfo.unused.start = ld.next_caddr;
	bootinfo.unused.end = 1u << uapi::INIT_CSPACE_RADIX;

	const ncpu = len(arch::cpus);
	let cpu_descs = loader::bootinfo_alloc(&ld,
		size(uapi::cpu_desc) * ncpu): *[*]uapi::cpu_desc;
	bootinfo.cpu_info = cpu_descs[..ncpu][..0];
	let cpu_descs = &bootinfo.cpu_info;
	for (let cpu &.. arch::cpus) {
		static append(cpu_descs, arch::cpu_info(cpu))!;
	};

	// Enter userspace
	log::printfln("Starting init with cmdline: {}", ld.ctx.cmdline);
	res::task_configure(ld.task, ld.cspace, ld.vspace)!;
	res::task_set_affinity(ld.task, arch::getcpu().id)!;
	res::task_resume(ld.task)!;

	const now = time::get_ticks();
	for (let cpu .. arch::cpus) {
		cpu.stats.time = now;
	};

	sched::scheduler_init();
	sched::schedule();
};

// Identifies a suitable memory area for bootstrapping and initializes a memory
// capability for it.
fn get_bootstrap_memory(
	ctx: *boot::context,
	cslot: *caps::cslot,
) (uint, *caps::capability) = {
	let mmax = 0u;
	let bootstrap_mem = types::UINT_MAX;
	for (let i = 0u; i < len(ctx.mmap); i += 1) {
		const area = &ctx.mmap[i];
		if (!mem_is_user_conventional(area)) {
			continue;
		};
		if (area.pages > mmax) {
			bootstrap_mem = i;
			mmax = area.pages;
		};
	};
	assert(bootstrap_mem != types::UINT_MAX,
		"No suitable memory area for bootstrap");
	const area = &ctx.mmap[bootstrap_mem];
	log::printfln("Selected memory area {:x} ({} pages) for bootstrap",
		area.phys, area.pages);
	const cap = res::memory_init_from_phys(cslot, area.phys, area.pages);
	return (bootstrap_mem, cap);
};

// Returns true if this memory area should be passed along to userspace as
// usable conventional memory.
fn mem_is_user_conventional(area: *boot::marea) bool = {
	if (area.mtype != mtype::CONVENTIONAL) {
		return false;
	};
	if (area.phys < 0x100000 || area.pages <= 1) {
		return false;
	};
	return true;
};

fn load_modules(
	ld: *loader::loader,
	ctx: *boot::context,
	desc: *[]uapi::module_desc,
) void = {
	loader::cap_range_begin(ld, &ld.bootinfo.modules);
	defer loader::cap_range_end(ld);

	let vaddr = uapi::INIT_STACK_ADDR + mmu::UPAGESIZE;
	for (let mod &.. ctx.mods[1..]) {
		const base = vaddr;
		const src = (mmu::phys_tokernel(mod.phys): *[*]u8)[..mod.length];

		for (let n = 0z; n < mod.length; n += mmu::PAGESIZE) {
			const (addr, cslot) = loader::cap_alloc(ld);
			const page = res::page_init(cslot, ld.memory)!;
			res::vspace_map(ld.vspace, vaddr, page, map_flag::W)!;
			vaddr += mmu::UPAGESIZE;
		};

		let dest = (base: *[*]u8)[..mod.length];
		dest[..] = src[..];

		static append(desc, uapi::module_desc {
			data = dest,
		})!;
	};
};
