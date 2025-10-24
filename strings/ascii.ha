use errors::{errno, EINVALID};

// Converts a slice of ASCII bytes into a str. Returns invalid if the input is
// not valid ASCII.
export fn fromascii(bytes: []u8) (str | errno) = {
	for (let b .. bytes) {
		if (b & 0x80 != 0) {
			return EINVALID;
		};
	};
	return *(&bytes: *str);
};

// Converts a string to a slice of ASCII bytes.
export fn toascii(s: str) ([]u8 | errno) = {
	let bytes = *(&s: *[]u8);
	for (let b .. bytes) {
		if (b & 0x80 != 0) {
			return EINVALID;
		};
	};
	return bytes;
};
