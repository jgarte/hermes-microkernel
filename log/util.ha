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

// Prints a string. This function exists to have a simple declaration for
// forward declarations, to allow modules to print to the kernel log without
// introducing circular dependencies.
export fn printstrs(s: str...) void = {
	for (let s .. s) {
		print(s);
	};
	println();
};

// Formats values for printing using the default format modifiers and writes
// them to a [[logger]] separated by spaces and followed by a line feed.
export fn fprintln(out: *logger, args: formattable...) size = {
	sync::acquire(&line_lock);
	defer sync::release(&line_lock);
	return fprint(out, args...) + write(out, ['\n']);
};
