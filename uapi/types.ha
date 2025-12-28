// A capability address.
export type caddr = u32;

// Flags that apply to the reply syscall.
export type reply_flag = enum u32 {
	NONE = 0,
	REPLY_TO = 1 << 0,
};
