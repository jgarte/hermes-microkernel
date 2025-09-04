// SPDX-License-Identifier: MPL-2.0
// (c) Hare authors <https://harelang.org>

// Returns true if the two byte sequences are identical.
//
// This function should NOT be used with sensitive data such as cryptographic
// hashes. In such a case, the constant-time [[crypto::compare]] should be used
// instead.
export fn equal(a: []u8, b: []u8) bool = {
	if (len(a) != len(b)) {
		return false;
	};
	for (let i = 0z; i < len(a); i += 1) {
		if (a[i] != b[i]) {
			return false;
		};
	};
	return true;
};
