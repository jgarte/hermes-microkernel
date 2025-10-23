.text

.global rt.sys_log
rt.sys_log:
	mov $0, %rax
	syscall
	ret
