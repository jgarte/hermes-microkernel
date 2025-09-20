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
