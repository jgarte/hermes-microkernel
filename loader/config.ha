// Radix of init's cspace.
export def INIT_CSPACE_RADIX: uint = 16;

// Size of init's stack (64KiB).
export def INIT_STACK_SIZE: size = 1 << 16;

// Capability address of the init task's cspace.
def INIT_CADDR_CSPACE: uint = 1;

// Capability address of the init task's vspace.
def INIT_CADDR_VSPACE: uint = 2;

// Capability address of the init task itself.
def INIT_CADDR_TASK: uint = 3;

// Address of first dynamically allocated capability.
def INIT_CADDR_DYNAMIC_START: uint = 16;
