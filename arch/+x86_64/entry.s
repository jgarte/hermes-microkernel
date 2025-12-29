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

.set NSYSCALL, 9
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
	andq $0xFF, %rax /* syscall number */
	cmpq $NSYSCALL, %rax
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

.extern syscall.recv
sys_recv:
	push $sysret
	jmp syscall.recv

.extern syscall.reply
sys_reply:
	push $sysret
	jmp syscall.reply

.data
systab:
	.quad sys_log		/* 0 */
	.quad sys_schedule	/* 1 */
	.quad sys_cpu_stat	/* 2 */
	.quad sys_ident		/* 3 */
	.quad sys_signal	/* 4 */
	.quad sys_wait		/* 5 */
	.quad sys_call		/* 6 */
	.quad sys_recv		/* 7 */
	.quad sys_reply		/* 8 */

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
// IRQs (PIC/APIC)
ISR_NOERR 32
ISR_NOERR 33
ISR_NOERR 34
ISR_NOERR 35
ISR_NOERR 36
ISR_NOERR 37
ISR_NOERR 38
ISR_NOERR 39
ISR_NOERR 40
ISR_NOERR 41
ISR_NOERR 42
ISR_NOERR 43
ISR_NOERR 44
ISR_NOERR 45
ISR_NOERR 46
ISR_NOERR 47
// IRQs (APIC)
ISR_NOERR 48
ISR_NOERR 49
ISR_NOERR 50
ISR_NOERR 51
ISR_NOERR 52
ISR_NOERR 53
ISR_NOERR 54
ISR_NOERR 55
ISR_NOERR 56
ISR_NOERR 57
ISR_NOERR 58
ISR_NOERR 59
ISR_NOERR 60
ISR_NOERR 61
ISR_NOERR 62
ISR_NOERR 63
ISR_NOERR 64
ISR_NOERR 65
ISR_NOERR 66
ISR_NOERR 67
ISR_NOERR 68
ISR_NOERR 69
ISR_NOERR 70
ISR_NOERR 71
ISR_NOERR 72
ISR_NOERR 73
ISR_NOERR 74
ISR_NOERR 75
ISR_NOERR 76
ISR_NOERR 77
ISR_NOERR 78
ISR_NOERR 79
ISR_NOERR 80
ISR_NOERR 81
ISR_NOERR 82
ISR_NOERR 83
ISR_NOERR 84
ISR_NOERR 85
ISR_NOERR 86
ISR_NOERR 87
ISR_NOERR 88
ISR_NOERR 89
ISR_NOERR 90
ISR_NOERR 91
ISR_NOERR 92
ISR_NOERR 93
ISR_NOERR 94
ISR_NOERR 95
ISR_NOERR 96
ISR_NOERR 97
ISR_NOERR 98
ISR_NOERR 99
ISR_NOERR 100
ISR_NOERR 101
ISR_NOERR 102
ISR_NOERR 103
ISR_NOERR 104
ISR_NOERR 105
ISR_NOERR 106
ISR_NOERR 107
ISR_NOERR 108
ISR_NOERR 109
ISR_NOERR 110
ISR_NOERR 111
ISR_NOERR 112
ISR_NOERR 113
ISR_NOERR 114
ISR_NOERR 115
ISR_NOERR 116
ISR_NOERR 117
ISR_NOERR 118
ISR_NOERR 119
ISR_NOERR 120
ISR_NOERR 121
ISR_NOERR 122
ISR_NOERR 123
ISR_NOERR 124
ISR_NOERR 125
ISR_NOERR 126
ISR_NOERR 127
ISR_NOERR 128
ISR_NOERR 129
ISR_NOERR 130
ISR_NOERR 131
ISR_NOERR 132
ISR_NOERR 133
ISR_NOERR 134
ISR_NOERR 135
ISR_NOERR 136
ISR_NOERR 137
ISR_NOERR 138
ISR_NOERR 139
ISR_NOERR 140
ISR_NOERR 141
ISR_NOERR 142
ISR_NOERR 143
ISR_NOERR 144
ISR_NOERR 145
ISR_NOERR 146
ISR_NOERR 147
ISR_NOERR 148
ISR_NOERR 149
ISR_NOERR 150
ISR_NOERR 151
ISR_NOERR 152
ISR_NOERR 153
ISR_NOERR 154
ISR_NOERR 155
ISR_NOERR 156
ISR_NOERR 157
ISR_NOERR 158
ISR_NOERR 159
ISR_NOERR 160
ISR_NOERR 161
ISR_NOERR 162
ISR_NOERR 163
ISR_NOERR 164
ISR_NOERR 165
ISR_NOERR 166
ISR_NOERR 167
ISR_NOERR 168
ISR_NOERR 169
ISR_NOERR 170
ISR_NOERR 171
ISR_NOERR 172
ISR_NOERR 173
ISR_NOERR 174
ISR_NOERR 175
ISR_NOERR 176
ISR_NOERR 177
ISR_NOERR 178
ISR_NOERR 179
ISR_NOERR 180
ISR_NOERR 181
ISR_NOERR 182
ISR_NOERR 183
ISR_NOERR 184
ISR_NOERR 185
ISR_NOERR 186
ISR_NOERR 187
ISR_NOERR 188
ISR_NOERR 189
ISR_NOERR 190
ISR_NOERR 191
ISR_NOERR 192
ISR_NOERR 193
ISR_NOERR 194
ISR_NOERR 195
ISR_NOERR 196
ISR_NOERR 197
ISR_NOERR 198
ISR_NOERR 199
ISR_NOERR 200
ISR_NOERR 201
ISR_NOERR 202
ISR_NOERR 203
ISR_NOERR 204
ISR_NOERR 205
ISR_NOERR 206
ISR_NOERR 207
ISR_NOERR 208
ISR_NOERR 209
ISR_NOERR 210
ISR_NOERR 211
ISR_NOERR 212
ISR_NOERR 213
ISR_NOERR 214
ISR_NOERR 215
ISR_NOERR 216
ISR_NOERR 217
ISR_NOERR 218
ISR_NOERR 219
ISR_NOERR 220
ISR_NOERR 221
ISR_NOERR 222
ISR_NOERR 223
ISR_NOERR 224
ISR_NOERR 225
ISR_NOERR 226
ISR_NOERR 227
ISR_NOERR 228
ISR_NOERR 229
ISR_NOERR 230
ISR_NOERR 231
ISR_NOERR 232
ISR_NOERR 233
ISR_NOERR 234
ISR_NOERR 235
ISR_NOERR 236
ISR_NOERR 237
ISR_NOERR 238
ISR_NOERR 239
ISR_NOERR 240
ISR_NOERR 241
ISR_NOERR 242
ISR_NOERR 243
ISR_NOERR 244
ISR_NOERR 245
ISR_NOERR 246
ISR_NOERR 247
ISR_NOERR 248
ISR_NOERR 249
ISR_NOERR 250
ISR_NOERR 251
ISR_NOERR 252
ISR_NOERR 253
ISR_NOERR 254
ISR_NOERR 255
