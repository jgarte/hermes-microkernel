// AP startup code
.extern arch.main.ap_main
.extern arch.main.ap_stack_base
.set AP_BASE, 0x8000

.code16
.org 0
.global _ap_bootstrap_start
_ap_bootstrap_start:
	cli

	/* Enable PSE, PAE */
	movl %cr4, %eax
	orl $((1 << 4) | (1 << 5)), %eax
	movl %eax, %cr4

	/* Load page tables */
	mov _ap_bootstrap_pml4-_ap_bootstrap_start+AP_BASE, %eax
	mov %eax, %cr3

	/* Enable SCE & LME (ref AMD vol 2 pg. 56) */
	movl $0xC0000080, %ecx
	rdmsr
	orl $(1 | (1 << 8)), %eax
	wrmsr

	/* Enable PE, WP, PG */
	movl %cr0, %eax
	orl $(1 | (1 << 16) | (1 << 31)), %eax
	movl %eax, %cr0

	/* Set up kernel GDT */
	lgdt gdtdesc-_ap_bootstrap_start+AP_BASE

	/* Jump to long mode */
	data32 ljmp $0x08,$(ap_premain-_ap_bootstrap_start+AP_BASE)

.global _ap_bootstrap_pml4
_ap_bootstrap_pml4:
	.word 0

gdt:
	.set PRESENT,	1 << 7
	.set NOT_SYS,	1 << 4
	.set EXEC,	1 << 3
	.set DC,	1 << 2
	.set RW,	1 << 1
	.set ACCESSED,	1 << 0

	.set GRAN_4K,	1 << 7
	.set SZ_32,	1 << 6
	.set LONG_MODE,	1 << 5
.gdt_null:
	.quad 0
.gdt_code:
	.long 0xFFFF
	.byte 0
	.byte PRESENT | NOT_SYS | EXEC | RW
	.byte GRAN_4K | LONG_MODE | 0xF
	.byte 0
.gdt_data:
	.long 0xFFFF
	.byte 0
	.byte PRESENT | NOT_SYS | RW
	.byte GRAN_4K | SZ_32 | 0xF
	.byte 0
.gdt_tss:
	.long 0x00000068
	.long 0x00CF8900
gdtdesc:
	.word (gdtdesc - gdt - 1)
	.long gdt - _ap_bootstrap_start + AP_BASE

.code64
.align 16
ap_premain:
	cli
	mov $0x10, %ax
	mov %ax, %ds
	mov %ax, %es
	mov %ax, %fs
	mov %ax, %gs
	mov %ax, %ss

	movq $arch.main.ap_stack_base, %rax
	movq (%rax), %rsp

	xor %rbp, %rbp
	lea arch.main.ap_main, %rcx
	jmp *%rcx

.global _ap_bootstrap_end
_ap_bootstrap_end:
