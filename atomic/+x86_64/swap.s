.section ".text.atomic.swapu8","ax"
.section ".text.atomic.swapi8","ax"
.global atomic.swapu8
.global atomic.swapi8
.type atomic.swapu8,@function
.type atomic.swapi8,@function
atomic.swapu8:
atomic.swapi8:
	movb %sil, %al
	lock xchgb (%rdi), %al
	ret

.section ".text.atomic.swapu16","ax"
.section ".text.atomic.swapi16","ax"
.global atomic.swapu16
.global atomic.swapi16
.type atomic.swapu16,@function
.type atomic.swapi16,@function
atomic.swapu16:
atomic.swapi16:
	movw %si, %ax
	lock xchgw (%rdi), %ax
	ret

.section ".text.atomic.swapu32","ax"
.section ".text.atomic.swapi32","ax"
.global atomic.swapu32
.global atomic.swapi32
.type atomic.swapu32,@function
.type atomic.swapi32,@function
atomic.swapu32:
atomic.swapi32:
	movl %esi, %eax
	lock xchgl (%rdi), %eax
	ret

.section ".text.atomic.swapu64","ax"
.section ".text.atomic.swapi64","ax"
.global atomic.swapu64
.global atomic.swapi64
.type atomic.swapu64,@function
.type atomic.swapi64,@function
atomic.swapu64:
atomic.swapi64:
	movq %rsi, %rax
	lock xchgq (%rdi), %rax
	ret
