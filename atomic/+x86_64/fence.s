.section ".text.atomic.mfence","ax"
.type atomic.mfence,@function
atomic.mfence:
	mfence
	ret
