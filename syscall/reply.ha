use arch;
use errors::{errno};
use log;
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
	const flags = arch::get_syscall_flags(): reply_flag;
	const reply = if (flags & reply_flag::REPLY_TO != 0) {
		abort(); // TODO
	} else {
		const task = get_task();
		yield &task.reply;
	};

	res::reply_invoke(reply, r1, r2)?;
};
