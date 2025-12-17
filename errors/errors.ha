// Error number returned from the kernel.
export type errno = !uint;

// An incorrect resource type was used in an operation.
export def EWRONGTYPE: errno = 1;

// Insufficient memory available for requested operation.
export def ENOMEM: errno = 2;

// An invalid parameter was supplied for an operation.
export def EINVALID: errno = 3;

// An invalid capability address was used.
export def EINVALCADDR: errno = 4;

// A parameter exceeds the permissible range.
export def ERANGE: errno = 5;

// A resource already exists at the given address.
export def EEXIST: errno = 6;

// A required resource does not exist.
export def ENOENT: errno = 7;

// A required resource is currently in use.
export def EBUSY: errno = 8;

// The requested operation is not supported for this resource type.
export def ENOTSUP: errno = 9;

// Invalid syscall.
export def ENOSYS: errno = 10;

// Use of invalid address.
export def EFAULT: errno = 11;

// VSpace mapping is missing a required level 1 page table.
export def EL1PT: errno = 12;

// VSpace mapping is missing a required level 2 page table.
export def EL2PT: errno = 13;

// VSpace mapping is missing a required level 3 page table.
export def EL3PT: errno = 14;

// VSpace mapping is missing a required level 4 page table.
export def EL4PT: errno = 15;

// A required resource was destroyed during the requested operation.
export def EDESTROYED: errno = 16;
