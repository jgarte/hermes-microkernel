// License: MPL-2.0
// (c) 2023 illiliti <illiliti@protonmail.com>

// TODO: riscv64, aarch64, ...

export type memorder = enum {
	RELAXED,
	CONSUME,
	ACQUIRE,
	RELEASE,
	ACQ_REL,
	SEQ_CST,
};

// load

export fn loadu8(ptr: *u8, mo: memorder = memorder::SEQ_CST) u8;
export fn loadi8(ptr: *i8, mo: memorder = memorder::SEQ_CST) i8;

export fn loadu16(ptr: *u16, mo: memorder = memorder::SEQ_CST) u16;
export fn loadi16(ptr: *i16, mo: memorder = memorder::SEQ_CST) i16;

export fn loadu32(ptr: *u32, mo: memorder = memorder::SEQ_CST) u32;
export fn loadi32(ptr: *i32, mo: memorder = memorder::SEQ_CST) i32;

export fn loadu64(ptr: *u64, mo: memorder = memorder::SEQ_CST) u64;
export fn loadi64(ptr: *i64, mo: memorder = memorder::SEQ_CST) i64;

// store

export fn storeu8(ptr: *u8, val: u8, mo: memorder = memorder::SEQ_CST) void;
export fn storei8(ptr: *i8, val: i8, mo: memorder = memorder::SEQ_CST) void;

export fn storeu16(ptr: *u16, val: u16, mo: memorder = memorder::SEQ_CST) void;
export fn storei16(ptr: *i16, val: i16, mo: memorder = memorder::SEQ_CST) void;

export fn storeu32(ptr: *u32, val: u32, mo: memorder = memorder::SEQ_CST) void;
export fn storei32(ptr: *i32, val: i32, mo: memorder = memorder::SEQ_CST) void;

export fn storeu64(ptr: *u64, val: u64, mo: memorder = memorder::SEQ_CST) void;
export fn storei64(ptr: *i64, val: i64, mo: memorder = memorder::SEQ_CST) void;

// compare and swap

export fn casu8(ptr: *u8, old: u8, new: u8, mo: memorder = memorder::SEQ_CST) bool;
export fn casi8(ptr: *i8, old: i8, new: i8, mo: memorder = memorder::SEQ_CST) bool;

export fn casu16(ptr: *u16, old: u16, new: u16, mo: memorder = memorder::SEQ_CST) bool;
export fn casi16(ptr: *i16, old: i16, new: i16, mo: memorder = memorder::SEQ_CST) bool;

export fn casu32(ptr: *u32, old: u32, new: u32, mo: memorder = memorder::SEQ_CST) bool;
export fn casi32(ptr: *i32, old: i32, new: i32, mo: memorder = memorder::SEQ_CST) bool;

export fn casu64(ptr: *u64, old: u64, new: u64, mo: memorder = memorder::SEQ_CST) bool;
export fn casi64(ptr: *i64, old: i64, new: i64, mo: memorder = memorder::SEQ_CST) bool;

// swap

export fn swapu8(ptr: *u8, new: u8, mo: memorder = memorder::SEQ_CST) u8;
export fn swapi8(ptr: *i8, new: i8, mo: memorder = memorder::SEQ_CST) i8;

export fn swapu16(ptr: *u16, new: u16, mo: memorder = memorder::SEQ_CST) u16;
export fn swapi16(ptr: *i16, new: i16, mo: memorder = memorder::SEQ_CST) i16;

export fn swapu32(ptr: *u32, new: u32, mo: memorder = memorder::SEQ_CST) u32;
export fn swapi32(ptr: *i32, new: i32, mo: memorder = memorder::SEQ_CST) i32;

export fn swapu64(ptr: *u64, new: u64, mo: memorder = memorder::SEQ_CST) u64;
export fn swapi64(ptr: *i64, new: i64, mo: memorder = memorder::SEQ_CST) i64;

// addition

export fn addu8(ptr: *u8, add: u8, mo: memorder = memorder::SEQ_CST) u8;
export fn addi8(ptr: *i8, add: i8, mo: memorder = memorder::SEQ_CST) i8;

export fn addu16(ptr: *u16, add: u16, mo: memorder = memorder::SEQ_CST) u16;
export fn addi16(ptr: *i16, add: i16, mo: memorder = memorder::SEQ_CST) i16;

export fn addu32(ptr: *u32, add: u32, mo: memorder = memorder::SEQ_CST) u32;
export fn addi32(ptr: *i32, add: i32, mo: memorder = memorder::SEQ_CST) i32;

export fn addu64(ptr: *u64, add: u64, mo: memorder = memorder::SEQ_CST) u64;
export fn addi64(ptr: *i64, add: i64, mo: memorder = memorder::SEQ_CST) i64;

// substraction

export fn subu8(ptr: *u8, sub: u8, mo: memorder = memorder::SEQ_CST) u8 = addu8(ptr, -sub, mo);
export fn subi8(ptr: *i8, sub: i8, mo: memorder = memorder::SEQ_CST) i8 = addi8(ptr, -sub, mo);

export fn subu16(ptr: *u16, sub: u16, mo: memorder = memorder::SEQ_CST) u16 = addu16(ptr, -sub, mo);
export fn subi16(ptr: *i16, sub: i16, mo: memorder = memorder::SEQ_CST) i16 = addi16(ptr, -sub, mo);

export fn subu32(ptr: *u32, sub: u32, mo: memorder = memorder::SEQ_CST) u32 = addu32(ptr, -sub, mo);
export fn subi32(ptr: *i32, sub: i32, mo: memorder = memorder::SEQ_CST) i32 = addi32(ptr, -sub, mo);

export fn subu64(ptr: *u64, sub: u64, mo: memorder = memorder::SEQ_CST) u64 = addu64(ptr, -sub, mo);
export fn subi64(ptr: *i64, sub: i64, mo: memorder = memorder::SEQ_CST) i64 = addi64(ptr, -sub, mo);

// bitwise OR

export fn oru8(ptr: *u8, or: u8, mo: memorder = memorder::SEQ_CST) u8;
export fn ori8(ptr: *i8, or: i8, mo: memorder = memorder::SEQ_CST) i8;

export fn oru16(ptr: *u16, or: u16, mo: memorder = memorder::SEQ_CST) u16;
export fn ori16(ptr: *i16, or: i16, mo: memorder = memorder::SEQ_CST) i16;

export fn oru32(ptr: *u32, or: u32, mo: memorder = memorder::SEQ_CST) u32;
export fn ori32(ptr: *i32, or: i32, mo: memorder = memorder::SEQ_CST) i32;

export fn oru64(ptr: *u64, or: u64, mo: memorder = memorder::SEQ_CST) u64;
export fn ori64(ptr: *i64, or: i64, mo: memorder = memorder::SEQ_CST) i64;

// bitwise AND

export fn andu8(ptr: *u8, and: u8, mo: memorder = memorder::SEQ_CST) u8;
export fn andi8(ptr: *i8, and: i8, mo: memorder = memorder::SEQ_CST) i8;

export fn andu16(ptr: *u16, and: u16, mo: memorder = memorder::SEQ_CST) u16;
export fn andi16(ptr: *i16, and: i16, mo: memorder = memorder::SEQ_CST) i16;

export fn andu32(ptr: *u32, and: u32, mo: memorder = memorder::SEQ_CST) u32;
export fn andi32(ptr: *i32, and: i32, mo: memorder = memorder::SEQ_CST) i32;

export fn andu64(ptr: *u64, and: u64, mo: memorder = memorder::SEQ_CST) u64;
export fn andi64(ptr: *i64, and: i64, mo: memorder = memorder::SEQ_CST) i64;

// bitwise XOR

export fn xoru8(ptr: *u8, xor: u8, mo: memorder = memorder::SEQ_CST) u8;
export fn xori8(ptr: *i8, xor: i8, mo: memorder = memorder::SEQ_CST) i8;

export fn xoru16(ptr: *u16, xor: u16, mo: memorder = memorder::SEQ_CST) u16;
export fn xori16(ptr: *i16, xor: i16, mo: memorder = memorder::SEQ_CST) i16;

export fn xoru32(ptr: *u32, xor: u32, mo: memorder = memorder::SEQ_CST) u32;
export fn xori32(ptr: *i32, xor: i32, mo: memorder = memorder::SEQ_CST) i32;

export fn xoru64(ptr: *u64, xor: u64, mo: memorder = memorder::SEQ_CST) u64;
export fn xori64(ptr: *i64, xor: i64, mo: memorder = memorder::SEQ_CST) i64;
