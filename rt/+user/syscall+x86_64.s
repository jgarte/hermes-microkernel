.text

.global rt.sys_log
rt.sys_log:
	mov $0, %rax
	syscall
	ret

.global rt.sys_call
rt.sys_call:
	/* TODO: Flags? */
	mov $1, %rax
	syscall
	ret
