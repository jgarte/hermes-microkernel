.section ".text.atomic.xoru8","ax"
.section ".text.atomic.xori8","ax"
.global atomic.xoru8
.global atomic.xori8
.type atomic.xoru8,@function
.type atomic.xori8,@function
atomic.xoru8:
atomic.xori8:
	lock xorb %sil, (%rdi)
	movb (%rdi), %al
	ret

.section ".text.atomic.xoru16","ax"
.section ".text.atomic.xori16","ax"
.global atomic.xoru16
.global atomic.xori16
.type atomic.xoru16,@function
.type atomic.xori16,@function
atomic.xoru16:
atomic.xori16:
	lock xorw %si, (%rdi)
	movw (%rdi), %ax
	ret

.section ".text.atomic.xoru32","ax"
.section ".text.atomic.xori32","ax"
.global atomic.xoru32
.global atomic.xori32
.type atomic.xoru32,@function
.type atomic.xori32,@function
atomic.xoru32:
atomic.xori32:
	lock xorl %esi, (%rdi)
	movl (%rdi), %eax
	ret

.section ".text.atomic.xoru64","ax"
.section ".text.atomic.xori64","ax"
.global atomic.xoru64
.global atomic.xori64
.type atomic.xoru64,@function
.type atomic.xori64,@function
atomic.xoru64:
atomic.xori64:
	lock xorq %rsi, (%rdi)
	movq (%rdi), %rax
	ret
