.text
.globl _start
_start:
	xor %rbp, %rbp
	movq %rsp, %rdi
	andq $-16, %rsp
	jmp rt.start_ha

.type _start, @function
.size _start, .-_start
