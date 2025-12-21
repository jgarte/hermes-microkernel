.section ".text.atomic.xoru8","ax"
.section ".text.atomic.xori8","ax"
.global atomic.xoru8
.global atomic.xori8
.type atomic.xoru8,@function
.type atomic.xori8,@function
atomic.xoru8:
atomic.xori8:
	movb (%rdi), %al
1:
	movb %al, %cl
	movb %al, %dl
	xorb %sil, %cl
	lock cmpxchgb %cl, (%rdi)
	jne 1b
	movb %dl, %al
	ret

.section ".text.atomic.xoru16","ax"
.section ".text.atomic.xori16","ax"
.global atomic.xoru16
.global atomic.xori16
.type atomic.xoru16,@function
.type atomic.xori16,@function
atomic.xoru16:
atomic.xori16:
	movw (%rdi), %ax
1:
	movw %ax, %cx
	movw %ax, %dx
	xorw %si, %cx
	lock cmpxchgw %cx, (%rdi)
	jne 1b
	movw %dx, %ax
	ret

.section ".text.atomic.xoru32","ax"
.section ".text.atomic.xori32","ax"
.global atomic.xoru32
.global atomic.xori32
.type atomic.xoru32,@function
.type atomic.xori32,@function
atomic.xoru32:
atomic.xori32:
	movl (%rdi), %eax
1:
	movl %eax, %ecx
	movl %eax, %edx
	xorl %esi, %ecx
	lock cmpxchgl %ecx, (%rdi)
	jne 1b
	movl %edx, %eax
	ret

.section ".text.atomic.xoru64","ax"
.section ".text.atomic.xori64","ax"
.global atomic.xoru64
.global atomic.xori64
.type atomic.xoru64,@function
.type atomic.xori64,@function
atomic.xoru64:
atomic.xori64:
	movq (%rdi), %rax
1:
	movq %rax, %rcx
	movq %rax, %rdx
	xorq %rsi, %rcx
	lock cmpxchgq %rcx, (%rdi)
	jne 1b
	movq %rdx, %rax
	ret
