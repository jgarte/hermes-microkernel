use arch;
use caps;
use errors::{errno};
use res;
use uapi;
use uapi::{reply_flag};

export fn reply(r1: u64, r2: u64, addr: uapi::caddr) (u64, u64) = {
	const cpu = arch::getcpu();
	arch::timestamp(cpu, &cpu.stats.kern);
	defer arch::timestamp(cpu, &cpu.stats.user);

	return return_void(do_reply(r1, r2, addr));
};

fn do_reply(r1: u64, r2: u64, addr: uapi::caddr) (void | errno) = {
	const cspace = get_cspace();

	const flags = arch::get_syscall_flags(): reply_flag;
	const reply = if (flags & reply_flag::REPLY_TO != 0) :reply {
		res::cspace_lock_read(cspace);

		match (res::cspace_resolve(cspace, addr)) {
		case let slot: *caps::cslot =>
			yield :reply, slot;
		case let err: errno =>
			res::cspace_unlock_read(cspace);
			return err;
		};
	} else {
		const task = get_task();
		yield &task.reply;
	};

	res::reply_invoke(reply, r1, r2)?;

	if (flags & reply_flag::REPLY_TO != 0) {
		res::cspace_unlock_read(cspace);
	};
};
