use res;
use uapi;

fn arch_install_caps(ld: *loader) void = {
	let ioctl_slot = res::cspace_resolve(ld.cspace, uapi::INIT_CADDR_IOCONTROL)!;
	res::iocontrol_init(ioctl_slot, ld.memory)!;
};
