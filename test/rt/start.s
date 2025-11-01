.text
.globl _start
_start:
	xor %rbp, %rbp
	andq $-16, %rsp
	jmp main

.type _start, @function
.size _start, .-_start
