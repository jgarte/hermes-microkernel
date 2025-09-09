# mov instructions are atomic on x86-64 and can be used to implement atomic load
.section ".text.atomic.loadu8","ax"
.section ".text.atomic.loadi8","ax"
.global atomic.loadu8
.global atomic.loadi8
.type atomic.loadu8,@function
.type atomic.loadi8,@function
atomic.loadu8:
atomic.loadi8:
	movb (%rdi), %al
	ret

.section ".text.atomic.loadu16","ax"
.section ".text.atomic.loadi16","ax"
.global atomic.loadu16
.global atomic.loadi16
.type atomic.loadu16,@function
.type atomic.loadi16,@function
atomic.loadu16:
atomic.loadi16:
	movw (%rdi), %ax
	ret

.section ".text.atomic.loadu32","ax"
.section ".text.atomic.loadi32","ax"
.global atomic.loadu32
.global atomic.loadi32
.type atomic.loadu32,@function
.type atomic.loadi32,@function
atomic.loadu32:
atomic.loadi32:
	movl (%rdi), %eax
	ret

.section ".text.atomic.loadu64","ax"
.section ".text.atomic.loadi64","ax"
.global atomic.loadu64
.global atomic.loadi64
.type atomic.loadu64,@function
.type atomic.loadi64,@function
atomic.loadu64:
atomic.loadi64:
	movq (%rdi), %rax
	ret
