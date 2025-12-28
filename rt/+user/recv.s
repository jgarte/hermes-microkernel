.text
.set SYS_recv,		7
.set SYS_reply,		8

.global rt.do_sys_recv
rt.do_sys_recv:
	/* TODO: Flags? */
	pushq %rsi
	mov $SYS_recv, %rax
	mov %rcx, %r10
	syscall
	/* TODO: Do something with syscall outcome register */
	/* TODO: Handle unknown functions */

	popq %rax	/* function table */

	pushq %rdi
	shrq $32, %rdi	/* function number */
	shlq $3, %rdi	/* ×8 */
	addq %rdi, %rax
	popq %rdi

	pushq $1f
	jmp *(%rax)

1:
	movq %rax, %rdi
	movq %rdx, %rsi
	movq $SYS_reply, %rax
	syscall
	ret
