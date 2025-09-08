.text
.globl _start
_start:
	xor %rbp, %rbp
	movq %rsp, %rdi
	andq $-16, %rsp
	jmp main

.type _start, @function
.size _start, .-_start
