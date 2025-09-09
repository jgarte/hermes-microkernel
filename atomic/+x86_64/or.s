.section ".text.atomic.oru8","ax"
.section ".text.atomic.ori8","ax"
.global atomic.oru8
.global atomic.ori8
.type atomic.oru8,@function
.type atomic.ori8,@function
atomic.oru8:
atomic.ori8:
	lock orb %sil, (%rdi)
	movb (%rdi), %al
	ret

.section ".text.atomic.oru16","ax"
.section ".text.atomic.ori16","ax"
.global atomic.oru16
.global atomic.ori16
.type atomic.oru16,@function
.type atomic.ori16,@function
atomic.oru16:
atomic.ori16:
	lock orw %si, (%rdi)
	movw (%rdi), %ax
	ret

.section ".text.atomic.oru32","ax"
.section ".text.atomic.ori32","ax"
.global atomic.oru32
.global atomic.ori32
.type atomic.oru32,@function
.type atomic.ori32,@function
atomic.oru32:
atomic.ori32:
	lock orl %esi, (%rdi)
	movl (%rdi), %eax
	ret

.section ".text.atomic.oru64","ax"
.section ".text.atomic.ori64","ax"
.global atomic.oru64
.global atomic.ori64
.type atomic.oru64,@function
.type atomic.ori64,@function
atomic.oru64:
atomic.ori64:
	lock orq %rsi, (%rdi)
	movq (%rdi), %rax
	ret
