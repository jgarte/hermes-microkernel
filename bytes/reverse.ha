// SPDX-License-Identifier: MPL-2.0
// (c) Hare authors <https://harelang.org>

// Reverses a slice of bytes in place.
export fn reverse(b: []u8) void = {
	for (let i = 0z; i < len(b) / 2; i += 1) {
		let x = b[i];
		b[i] = b[len(b) - i - 1];
		b[len(b) - i - 1] = x;
	};
};
