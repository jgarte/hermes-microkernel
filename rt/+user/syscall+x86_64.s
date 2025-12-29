.text
.set SYS_log,		0
.set SYS_schedule,	1
.set SYS_cpu_stat,	2
.set SYS_ident,		3
.set SYS_signal,	4
.set SYS_wait,		5
.set SYS_call,		6
.set SYS_recv,		7
.set SYS_reply,		8
.set REPLY_FLAG_REPLY_TO, 1 << 0

.global rt.do_sys_log
rt.do_sys_log:
	mov $SYS_log, %rax
	syscall
	ret

.global rt.do_sys_schedule
rt.do_sys_schedule:
	mov $SYS_schedule, %rax
	syscall
	ret

.global rt.do_sys_cpu_stat
rt.do_sys_cpu_stat:
	mov $SYS_cpu_stat, %rax
	syscall
	ret

.global rt.do_sys_ident
rt.do_sys_ident:
	mov $SYS_ident, %rax
	syscall
	ret

.global rt.do_sys_signal
rt.do_sys_signal:
	mov $SYS_signal, %rax
	syscall
	ret

.global rt.do_sys_wait
rt.do_sys_wait:
	mov $SYS_wait, %rax
	syscall
	ret

.global rt.do_sys_call
rt.do_sys_call:
	/* TODO: Flags? */
	mov $SYS_call, %rax
	mov %rcx, %r10
	syscall
	ret

.global rt.do_sys_reply
rt.do_sys_reply:
	mov $SYS_reply, %rax
	syscall
	ret

.global rt.do_sys_reply_to
rt.do_sys_reply_to:
	mov $(SYS_reply | (REPLY_FLAG_REPLY_TO) << 8), %rax
	syscall
	ret

.global rt.do_enosys
rt.do_enosys:
	mov $1337, %rax
	syscall
	ret
