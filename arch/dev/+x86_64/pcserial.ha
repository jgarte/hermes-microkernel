use arch::x86_64;
use log;
use sync;

// TODO: Figure out a clean way to hand over control of the serial port (and
// kernel logs?) to userspace eventually.

export type serial_logger = struct {
	log::logger,
	base: u16,
	lock: sync::spinlock,
};

// Initializes the serial logger.
export fn serial_init(port: *serial_logger, base: u16) void = {
	port.base = base;
	port.write = &serial_write;
	port.lock = sync::SPINLOCK_INIT;
	serial_outb(base, IER,    0x00);   // Disable interrupts
	serial_outb(base, LCR,    0x80);   // Enable divisor mode
	serial_outb(base, DL_LSB, 0x01);   // Div Low:  01 Set the port to 115200 bps
	serial_outb(base, DL_MSB, 0x00);   // Div High: 00
	serial_outb(base, LCR,    0x03);   // Disable divisor mode, set parity
	serial_outb(base, FCR,    0xC7);   // Enable FIFO and clear
	serial_outb(base, MCR,    0x0B);   // Enable OUT1 & OUT2
	log::register(port);
};

fn serial_inb(base: u16, reg: u16) u8 = {
	return x86_64::inb(base + reg);
};

fn serial_outb(base: u16, reg: u16, val: u8) void = {
	x86_64::outb(base + reg, val);
};

fn serial_ready(base: u16) bool = {
	return (serial_inb(base, LSR) & THRE) != 0;
};

fn serial_putc(base: u16, val: u8) void = {
	for (!serial_ready(base)) void;
	serial_outb(base, THR, val);
};

fn serial_write(port: *log::logger, buf: const []u8) void = {
	const port = port: *serial_logger;
	sync::acquire(&port.lock);
	defer sync::release(&port.lock);

	for (let i = 0z; i < len(buf); i += 1) {
		if (buf[i] == '\n') {
			serial_putc(port.base, '\r');
		};
		serial_putc(port.base, buf[i]);
	};
};
