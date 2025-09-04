// Log write function.
export type writer = fn(sink: *logger, data: const []u8) void;

// Logger implementation.
export type logger = struct {
	write: nullable *writer,
	next: nullable *logger,
};

let head: nullable *logger = null;

// Registers a new logger with a static lifetime.
export fn register(sink: *logger) void = {
	assert(sink.write != null, "log::register: invalid sink");
	sink.next = head;
	head = sink;
};

fn write(sink: *logger, data: []u8) size = {
	assert(sink.write != null);
	const wr = sink.write as *writer;
	wr(sink, data);
	return len(data);
};

const empty = logger {
	write = &empty_write,
	next = null,
};

fn empty_write(_: *logger, _: const []u8) void = void;

const all = logger {
	write = &all_write,
	next = null,
};

fn all_write(_: *logger, data: const []u8) void = {
	for (let cur = head; cur != null; cur = (cur: *logger).next) {
		const cur = cur: *logger;
		write(cur, data);
	};
};
