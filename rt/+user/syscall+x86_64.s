.text
.set SYS_log,		0
.set SYS_schedule,	1
.set SYS_ident,		2
.set SYS_call,		3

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

.global rt.do_sys_ident
rt.do_sys_ident:
	mov $SYS_ident, %rax
	syscall
	ret

.global rt.do_sys_call
rt.do_sys_call:
	/* TODO: Flags? */
	mov $SYS_call, %rax
	mov %rcx, %r10
	syscall
	ret

.global rt.do_enosys
rt.do_enosys:
	mov $1337, %rax
	syscall
	ret
