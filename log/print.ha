// SPDX-License-Identifier: MPL-2.0
// (c) Hare authors <https://harelang.org>

use format::utf8;
use strconv;
use strings;
use sync;
use types;

let lock = sync::SPINLOCK_INIT;

// Formats values for printing using the default format modifiers and writes
// them to a [[logger]] separated by spaces.
export fn fprint(h: *logger, args: formattable...) size = {
	sync::acquire(&lock);
	defer sync::release(&lock);

	let mod = mods { ... };
	let n = 0z;
	for (let i = 0z; i < len(args); i += 1) {
		n += format(h, args[i], &mod);
		if (i != len(args) - 1) {
			n += format(h, " ", &mod);
		};
	};
	return n;
};

// Formats text for printing and writes it to a [[logger]].
export fn fprintf(
	h: *logger,
	fmt: str,
	args: field...
) size = {
	sync::acquire(&lock);
	defer sync::release(&lock);

	let n = 0z;
	let it = iter(fmt, args);
	for (true) match (next(&it)) {
	case done => break;
	case let s: str =>
		n += format(h, s, &mods { ... });
	case let f: (formattable, mods) =>
		n += format(h, f.0, &f.1);
	};

	assert(!it.checkunused || it.idx == len(args), "Too many parameters given");
	return n;
};

fn format(
	out: *logger,
	arg: formattable,
	mod: *mods,
) size = {
	let start = 0z;
	// guaranteed not to have starting padding in either of these cases
	// saves the extra format_raw()
	if (mod.width > 0 && mod.alignment != alignment::LEFT) {
		let width = format_raw(&empty, arg, mod);
		let pad = if (width > mod.width) 0z else mod.width - width;

		switch (mod.alignment) {
		case alignment::LEFT => abort();
		case alignment::CENTER => start = (pad + 1) / 2;
		case alignment::RIGHT => start = pad;
		};
	};

	let z = 0z;
	for (z < start) {
		z += write(out, utf8::encoderune(mod.pad));
	};
	z += format_raw(out, arg, mod);
	for (z < mod.width) {
		z += write(out, utf8::encoderune(mod.pad));
	};

	return z;
};

fn format_raw(
	out: *logger,
	arg: formattable,
	mod: *mods,
) size = {
	match (arg) {
	case void =>
		return write(out, strings::toutf8("void"));
	case let r: rune =>
		return write(out, utf8::encoderune(r));
	case let s: str =>
		if (mod.prec > 0 && mod.prec < len(s)) {
			s = strings::sub(s, 0, mod.prec);
		};
		return write(out, strings::toutf8(s));
	case let b: bool =>
		return write(out, strings::toutf8(if (b) "true" else "false"));
	case let p: uintptr =>
		const s = strconv::uptrtos(p, mod.base);
		return write(out, strings::toutf8(s));
	case let v: nullable *opaque =>
		match (v) {
		case let v: *opaque =>
			let z = write(out, strings::toutf8("0x"));
			const s = strconv::uptrtos(v: uintptr, strconv::base::HEX_LOWER);
			z += write(out, strings::toutf8(s));
			return z;
		case null =>
			return write(out, strings::toutf8("(null)"));
		};
	case let i: types::integer =>
		let neg = false;
		let i: u64 = match (i) {
		case let i: i8 =>
			neg = i < 0;
			yield (if (neg) -i else i): u64;
		case let i: i16 =>
			neg = i < 0;
			yield (if (neg) -i else i): u64;
		case let i: i32 =>
			neg = i < 0;
			yield (if (neg) -i else i): u64;
		case let i: i64 =>
			neg = i < 0;
			yield (if (neg) -i else i): u64;
		case let i: int =>
			neg = i < 0;
			yield (if (neg) -i else i): u64;
		case let i: u8 => yield i;
		case let i: u16 => yield i;
		case let i: u32 => yield i;
		case let i: u64 => yield i;
		case let i: uint => yield i;
		case let i: size => yield i;
		};
		let sign = if (neg) "-" else {
			yield switch (mod.neg) {
			case neg::PLUS => yield "+";
			case neg::SPACE => yield " ";
			case neg::NONE => yield "";
			};
		};

		let i = strconv::u64tos(i, mod.base);
		let pad = if (mod.prec < len(sign) + len(i)) {
			yield 0z;
		} else {
			yield mod.prec - len(sign) - len(i);
		};

		let z = write(out, strings::toutf8(sign));
		for (let i = 0z; i < pad) {
			i += write(out, ['0']);
		};
		z += pad;
		const bytes = strings::toutf8(i);
		if (mod.prec > 0 && len(bytes) > mod.prec) {
			bytes = bytes[..mod.prec];
		};
		return z + write(out, bytes);
	};
};
