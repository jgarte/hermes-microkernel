.section ".text.atomic.oru8","ax"
.section ".text.atomic.ori8","ax"
.global atomic.oru8
.global atomic.ori8
.type atomic.oru8,@function
.type atomic.ori8,@function
atomic.oru8:
atomic.ori8:
	movb (%rdi), %al
1:
	movb %al, %cl
	movb %al, %dl
	orb  %sil, %cl
	lock cmpxchgb %cl, (%rdi)
	jne 1b
	movb %dl, %al
	ret

.section ".text.atomic.oru16","ax"
.section ".text.atomic.ori16","ax"
.global atomic.oru16
.global atomic.ori16
.type atomic.oru16,@function
.type atomic.ori16,@function
atomic.oru16:
atomic.ori16:
	movw (%rdi), %ax
1:
	movw %ax, %cx
	movw %ax, %dx
	orw  %si, %cx
	lock cmpxchgw %cx, (%rdi)
	jne 1b
	movw %dx, %ax
	ret

.section ".text.atomic.oru32","ax"
.section ".text.atomic.ori32","ax"
.global atomic.oru32
.global atomic.ori32
.type atomic.oru32,@function
.type atomic.ori32,@function
atomic.oru32:
atomic.ori32:
	movl (%rdi), %eax
1:
	movl %eax, %ecx
	movl %eax, %edx
	orl  %esi, %ecx
	lock cmpxchgl %ecx, (%rdi)
	jne 1b
	movl %edx, %eax
	ret

.section ".text.atomic.oru64","ax"
.section ".text.atomic.ori64","ax"
.global atomic.oru64
.global atomic.ori64
.type atomic.oru64,@function
.type atomic.ori64,@function
atomic.oru64:
	movq (%rdi), %rax
1:
	movq %rax, %rcx
	movq %rax, %rdx
	orq  %rsi, %rcx
	lock cmpxchgq %rcx, (%rdi)
	jne 1b
	movq %rdx, %rax
	ret
