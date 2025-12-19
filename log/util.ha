// SPDX-License-Identifier: MPL-2.0
// (c) Hare authors <https://harelang.org>

use sync;

// Spinlock used to prevent CPUs from fighting over the kernel log. Ensures a
// complete line is (usually) written before the next CPU can write.
let line_lock = sync::SPINLOCK_INIT;

// Formats text for printing and writes it to all registered loggers.
export fn printf(fmt: str, args: field...) size =
	fprintf(&all, fmt, args...);

// Formats text for printing and writes it to all registered loggers, followed
// by a line feed.
export fn printfln(fmt: str, args: field...) size =
	fprintfln(&all, fmt, args...);

// Formats text for printing and writes it to a [[logger]], followed by a
// line feed.
export fn fprintfln(
	out: *logger,
	fmt: str,
	args: field...
) size = {
	sync::acquire(&line_lock);
	defer sync::release(&line_lock);
	return fprintf(out, fmt, args...) + write(out, ['\n']);
};

// Formats values for printing using the default format modifiers and writes
// them to all registered loggers separated by spaces.
export fn print(args: formattable...) size =
	fprint(&all, args...);

// Formats values for printing using the default format modifiers and writes
// them to all registered loggers separated by spaces and followed by a line
// feed.
export fn println(args: formattable...) size =
	fprintln(&all, args...);

// Debug print helper which is easy to forward declare.
export fn print_debug(items: (str | u64)...) void = {
	sync::acquire(&line_lock);
	defer sync::release(&line_lock);

	for (let item .. items) {
		match (item) {
		case let s: str =>
			print(s);
		case let u: u64 =>
			printf("{:x}", u);
		};
		print(" ");
	};
	print("\n");
};

// Formats values for printing using the default format modifiers and writes
// them to a [[logger]] separated by spaces and followed by a line feed.
export fn fprintln(out: *logger, args: formattable...) size = {
	sync::acquire(&line_lock);
	defer sync::release(&line_lock);
	return fprint(out, args...) + write(out, ['\n']);
};
