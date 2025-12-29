.text
.set SYS_recv,		7
.set SYS_reply,		8
.set ENOSYS,		10

.global rt.do_sys_recv
rt.do_sys_recv:
	pushq %rcx	/* user data */
	pushq %rsi	/* function table */
	pushq %rdx	/* number of functions */

	mov $SYS_recv, %rax
	mov %rcx, %r10
	syscall
	cmp $0, %al
	jne 2f

	popq %r11	/* number of functions */
	popq %rax	/* function table */

	pushq %rdi
	shrq $32, %rdi	/* function number */
	cmpq %rdi, %r11
	jl 3f
	shlq $3, %rdi	/* ×8 */
	addq %rdi, %rax
	popq %rdi

	/* TODO: %rdi should be preserved, contains caller SYS_call flags */
	popq %rdi	/* user data */

	pushq $1f
	jmp *(%rax)

	/* Return normally via SYS_reply */
1:	movq %rax, %rdi
	movq %rdx, %rsi
	movq $SYS_reply, %rax
	syscall
	ret

	/* Error path from SYS_recv */
2:	addq $24, %rsp
	/* Indicate that the error occured during SYS_recv */
	orq $(1 << 8), %rax
	ret

	/* Reply to caller with ENOSYS */
3:	addq $16, %rsp
	movq $SYS_reply, %rax
	movq $ENOSYS, %rdi
	xorq %rsi, %rsi
	syscall
	ret
