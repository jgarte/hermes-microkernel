.section ".text.atomic.andu8","ax"
.section ".text.atomic.andi8","ax"
.global atomic.andu8
.global atomic.andi8
.type atomic.andu8,@function
.type atomic.andi8,@function
atomic.andu8:
atomic.andi8:
	lock andb %sil, (%rdi)
	movb (%rdi), %al
	ret

.section ".text.atomic.andu16","ax"
.section ".text.atomic.andi16","ax"
.global atomic.andu16
.global atomic.andi16
.type atomic.andu16,@function
.type atomic.andi16,@function
atomic.andu16:
atomic.andi16:
	lock andw %si, (%rdi)
	movw (%rdi), %ax
	ret

.section ".text.atomic.andu32","ax"
.section ".text.atomic.andi32","ax"
.global atomic.andu32
.global atomic.andi32
.type atomic.andu32,@function
.type atomic.andi32,@function
atomic.andu32:
atomic.andi32:
	lock andl %esi, (%rdi)
	movl (%rdi), %eax
	ret

.section ".text.atomic.andu64","ax"
.section ".text.atomic.andi64","ax"
.global atomic.andu64
.global atomic.andi64
.type atomic.andu64,@function
.type atomic.andi64,@function
atomic.andu64:
atomic.andi64:
	lock andq %rsi, (%rdi)
	movq (%rdi), %rax
	ret
