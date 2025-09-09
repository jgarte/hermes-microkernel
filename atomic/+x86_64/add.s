.section ".text.atomic.addu8","ax"
.section ".text.atomic.addi8","ax"
.global atomic.addu8
.global atomic.addi8
.type atomic.addu8,@function
.type atomic.addi8,@function
atomic.addu8:
atomic.addi8:
	lock xaddb %sil, (%rdi)
	movb (%rdi), %al
	ret

.section ".text.atomic.addu16","ax"
.section ".text.atomic.addi16","ax"
.global atomic.addu16
.global atomic.addi16
.type atomic.addu16,@function
.type atomic.addi16,@function
atomic.addu16:
atomic.addi16:
	lock xaddw %si, (%rdi)
	movw (%rdi), %ax
	ret

.section ".text.atomic.addu32","ax"
.section ".text.atomic.addi32","ax"
.global atomic.addu32
.global atomic.addi32
.type atomic.addu32,@function
.type atomic.addi32,@function
atomic.addu32:
atomic.addi32:
	lock xaddl %esi, (%rdi)
	movl (%rdi), %eax
	ret

.section ".text.atomic.addu64","ax"
.section ".text.atomic.addi64","ax"
.global atomic.addu64
.global atomic.addi64
.type atomic.addu64,@function
.type atomic.addi64,@function
atomic.addu64:
atomic.addi64:
	lock xaddq %rsi, (%rdi)
	movq (%rdi), %rax
	ret
