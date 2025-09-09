# compare and swap
.section ".text.atomic.casu8","ax"
.section ".text.atomic.casi8","ax"
.global atomic.casu8
.global atomic.casi8
.type atomic.casu8,@function
.type atomic.casi8,@function
atomic.casu8:
atomic.casi8:
	movb %sil, %al
	lock cmpxchgb %dl, (%rdi)
	setzb %al
	ret

.section ".text.atomic.casu16","ax"
.section ".text.atomic.casi16","ax"
.global atomic.casu16
.global atomic.casi16
.type atomic.casu16,@function
.type atomic.casi16,@function
atomic.casu16:
atomic.casi16:
	movw %si, %ax
	lock cmpxchgw %dx, (%rdi)
	setzb %al
	ret

.section ".text.atomic.casu32","ax"
.section ".text.atomic.casi32","ax"
.global atomic.casu32
.global atomic.casi32
.type atomic.casu32,@function
.type atomic.casi32,@function
atomic.casu32:
atomic.casi32:
	movl %esi, %eax
	lock cmpxchgl %edx, (%rdi)
	setzb %al
	ret

.section ".text.atomic.casu64","ax"
.section ".text.atomic.casi64","ax"
.global atomic.casu64
.global atomic.casi64
.type atomic.casu64,@function
.type atomic.casi64,@function
atomic.casu64:
atomic.casi64:
	movq %rsi, %rax
	lock cmpxchgq %rdx, (%rdi)
	setzb %al
	ret
