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
	sink.next = head;
	head = sink;
};

fn write(data: []u8) void = {
	for (let node = head; node != null; node = (node: *logger).next) {
		const node = node as *logger;
		assert(node.write != null);
		const wr = node.write as *writer;
		wr(node, data);
	};
};
