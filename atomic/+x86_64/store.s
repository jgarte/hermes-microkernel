# technically lock prefix is redundant but let's keep it to be explicit that
# operation is atomic
.section ".text.atomic.storeu8","ax"
.section ".text.atomic.storei8","ax"
.global atomic.storeu8
.global atomic.storei8
.type atomic.storeu8,@function
.type atomic.storei8,@function
atomic.storeu8:
atomic.storei8:
	lock xchgb (%rdi), %sil
	ret

.section ".text.atomic.storeu16","ax"
.section ".text.atomic.storei16","ax"
.global atomic.storeu16
.global atomic.storei16
.type atomic.storeu16,@function
.type atomic.storei16,@function
atomic.storeu16:
atomic.storei16:
	lock xchgw (%rdi), %si
	ret

.section ".text.atomic.storeu32","ax"
.section ".text.atomic.storei32","ax"
.global atomic.storeu32
.global atomic.storei32
.type atomic.storeu32,@function
.type atomic.storei32,@function
atomic.storeu32:
atomic.storei32:
	lock xchgl (%rdi), %esi
	ret

.section ".text.atomic.storeu64","ax"
.section ".text.atomic.storei64","ax"
.global atomic.storeu64
.global atomic.storei64
.type atomic.storeu64,@function
.type atomic.storei64,@function
atomic.storeu64:
atomic.storei64:
	lock xchgq (%rdi), %rsi
	ret
