// Kernel entry points - exceptions, interrupts, and syscalls
// License: GPL-3.0-only
// License: NCSA
// (c) 2021 K. Lange <klange@toaruos.org>
// (c) 2022 Drew DeVault <sir@cmpwn.com>
.text

// arch/+x86_64/cpu.ha
.set CPULOCAL_KERNEL_STACK,	8
.set CPULOCAL_USER_STACK,	16
.set CPULOCAL_TASK,		24

.macro IRQ index byte
	.global arch._irq\index
	.type arch._irq\index, @function
	arch._irq\index:
		pushq $0
		pushq $\byte
		jmp isr_common
.endm

.macro ISR_NOERR index
	.global arch._isr\index
	.type arch._isr\index, @function
	arch._isr\index:
		pushq $0
		pushq $\index
		jmp isr_common
.endm

.macro ISR_ERR index
	.global arch._isr\index
	.type arch._isr\index, @function
	arch._isr\index:
		pushq $\index
		jmp isr_common
.endm

// Exceptions
ISR_NOERR 0
ISR_NOERR 1
ISR_NOERR 2
ISR_NOERR 3
ISR_NOERR 4
ISR_NOERR 5
ISR_NOERR 6
ISR_NOERR 7
ISR_ERR 8
ISR_NOERR 9
ISR_ERR 10
ISR_ERR 11
ISR_ERR 12
ISR_ERR 13
ISR_ERR 14
ISR_NOERR 15
ISR_NOERR 16
ISR_NOERR 17
ISR_NOERR 18
ISR_NOERR 19
ISR_NOERR 20
ISR_NOERR 21
ISR_NOERR 22
ISR_NOERR 23
ISR_NOERR 24
ISR_NOERR 25
ISR_NOERR 26
ISR_NOERR 27
ISR_NOERR 28
ISR_NOERR 29
ISR_NOERR 30
ISR_NOERR 31
// IRQs
IRQ 0, 32
IRQ 1, 33
IRQ 2, 34
IRQ 3, 35
IRQ 4, 36
IRQ 5, 37
IRQ 6, 38
IRQ 7, 39
IRQ 8, 40
IRQ 9, 41
IRQ 10, 42
IRQ 11, 43
IRQ 12, 44
IRQ 13, 45
IRQ 14, 46
IRQ 15, 47
// IPI
ISR_NOERR 48
ISR_NOERR 49

.macro _swapgs
	cmpq $8, 24(%rsp)
	je 1f
	swapgs
1:
.endm

.extern arch.isr_handler
.type arch.isr_handler, @function

.global isr_common
isr_common:
	_swapgs

	push %rax
	push %rbx
	push %rcx
	push %rdx
	push %rsi
	push %rdi
	push %rbp
	push %r8
	push %r9
	push %r10
	push %r11
	push %r12
	push %r13
	push %r14
	push %r15

	// TODO: Store fs/fsbase
	push $0
	push $0

	cld

	mov %rsp, %rdi
	mov %gs:CPULOCAL_KERNEL_STACK, %rsp

	xorq %rbp, %rbp /* Reset frame pointer */
	call arch.isr_handler
_isr_exit:
	mov %rax, %rsp

	// TODO: Restore fs/fsbase
	pop %r15
	pop %r15

	pop %r15
	pop %r14
	pop %r13
	pop %r12
	pop %r11
	pop %r10
	pop %r9
	pop %r8
	pop %rbp
	pop %rdi
	pop %rsi
	pop %rdx
	pop %rcx
	pop %rbx
	pop %rax

	_swapgs

	// Clean up error code and interrupt #
	add $16, %rsp

	iretq

.global arch.isr_return
.type arch.isr_return,@function
arch.isr_return:
	mov %rdi, %rax
	jmp _isr_exit

.set NSYSCALL, 7
.set ENOSYS,   10

.globl arch.syscall
arch.syscall:
	swapgs
	mov %rsp, %gs:CPULOCAL_USER_STACK

	/*
	 * Store System-V callee-saved registers
	 *
	 * These are not restored on a normal sysretq, because the internal
	 * kernel ABI is System-V so the callee-saved registers are saved and
	 * restored by the system call handler.
	 *
	 * We stash these in the task context in case we don't return from the
	 * syscall and schedule another task instead, e.g. on SYS_schedule.
	 */
	mov %gs:CPULOCAL_TASK, %rsp
	movq %rbx, 120(%rsp)
	movq %rbp, 80(%rsp)
	movq %r12, 40(%rsp)
	movq %r13, 32(%rsp)
	movq %r14, 24(%rsp)
	movq %r15, 16(%rsp)

	/* See also arch/+x86_64/context.ha:set_abi_return */
	mov %gs:CPULOCAL_KERNEL_STACK, %rsp
	push %r11	/* rflags */
	push %rcx	/* rip */
	push %rbp	/* frame pointer */
	push %rax	/* syscall number + flags (x-ref arch::get_syscall_flags) */
	movq %r10, %rcx /* System-V ABI 4th argument */

	xorq %rbp, %rbp /* reset frame pointer */
	and $0xFF, %rax /* syscall number */
	cmp $NSYSCALL, %rax
	jl 1f

	mov $ENOSYS, %rax
	mov  8(%rsp), %rbp
	mov 16(%rsp), %rcx
	mov 24(%rsp), %r11
	mov %gs:CPULOCAL_USER_STACK, %rsp
	swapgs
	sysretq

1:
	shl $3, %rax    /* ×8 (size(uintptr)) */
	add $systab, %rax
	jmp *(%rax)

sysret:
	mov  8(%rsp), %rbp
	mov 16(%rsp), %rcx
	mov 24(%rsp), %r11
	mov %gs:CPULOCAL_USER_STACK, %rsp
	swapgs
	sysretq

.extern syscall.log
sys_log:
	push $sysret
	jmp syscall.log

.extern syscall.schedule
sys_schedule:
	push $sysret
	jmp syscall.schedule

.extern syscall.cpu_stat
sys_cpu_stat:
	push $sysret
	jmp syscall.cpu_stat

.extern syscall.ident
sys_ident:
	push $sysret
	jmp syscall.ident

.extern syscall.signal
sys_signal:
	push $sysret
	jmp syscall.signal

.extern syscall.wait
sys_wait:
	push $sysret
	jmp syscall.wait

.extern syscall.call
sys_call:
	push $sysret
	mov %r10, %rcx
	jmp syscall.call

.data
systab:
	.quad sys_log		/* 0 */
	.quad sys_schedule	/* 1 */
	.quad sys_cpu_stat	/* 2 */
	.quad sys_ident		/* 3 */
	.quad sys_signal	/* 4 */
	.quad sys_wait		/* 5 */
	.quad sys_call		/* 6 */
