use arch::x86_64;
use mmu;
use log;
use sync;

// Number of rows in the VGA console.
export def VGA_ROWS: size = 25;

// Number of columns in the VGA console.
export def VGA_COLS: size = 80;

// Number of cells in the VGA console.
export def VGA_CELLS: size = VGA_ROWS * VGA_COLS;

// Physical address of the VGA console buffer.
export const VGA_BASE: uintptr = 0xb8000;

// VGA text console color codes.
export type vga_color = enum u8 {
	BLACK = 0,
	BLUE = 1,
	GREEN = 2,
	CYAN = 3,
	RED = 4,
	MAGENTA = 5,
	BROWN = 6,
	LIGHT_GREY = 7,
	DARK_GREY = 8,
	LIGHT_BLUE = 9,
	LIGHT_GREEN = 10,
	LIGHT_CYAN = 11,
	LIGHT_RED = 12,
	LIGHT_MAGENTA = 13,
	LIGHT_BROWN = 14,
	WHITE = 15,
};

export type vga_logger = struct {
	log::logger,
	cells: *[VGA_CELLS]u16,
	row: uint,
	col: uint,
	lock: sync::spinlock,
};

// Initializes the VGA logger.
export fn vga_init(state: *vga_logger) void = {
	state.write = &vga_write;
	state.cells = mmu::kernel_mmap(VGA_BASE,
		size([VGA_CELLS]u16), true): *[VGA_CELLS]u16;
	vga_disable_cursor();
	vga_init_pos(state);
	log::register(state);
};

fn vga_init_pos(state: *vga_logger) void = {
	let last = VGA_ROWS - 1;
	for (let row = VGA_ROWS - 1; row > 0; row -= 1) {
		let empty = true;
		for (let col = 0z; col < VGA_COLS; col += 1) {
			const val = state.cells[(row - 1) * VGA_COLS + col] & 0xFF;
			if (val != 0 && val != ' ') {
				empty = false;
				break;
			};
		};
		if (!empty) {
			last = row;
			break;
		};
	};
	state.row = last: uint;
};

fn vga_disable_cursor() void = {
	x86_64::outb(0x3D4, 0x0A);
	x86_64::outb(0x3D5, 0x20);
};

fn vga_mkcell(rn: u8, bg: vga_color, fg: vga_color) u16 = {
	return rn: u16 | (fg | bg << 4): u16 << 8;
};

fn vga_putc(state: *vga_logger, rn: u8) void = {
	switch (rn) {
	case '\n' =>
		state.row += 1;
		state.col = 0;
	case '\r' =>
		state.col = 0;
	case '\t' =>
		state.col += 8 - state.col % 8;
	case =>
		const val = vga_mkcell(rn,
			vga_color::BLACK, vga_color::LIGHT_GREY);
		state.cells[state.row * VGA_COLS + state.col] = val;
		state.col += 1;
	};
	if (state.col >= VGA_COLS) {
		state.row += 1;
		state.col = 0;
	};
	if (state.row >= VGA_ROWS) {
		const last_row = (VGA_ROWS - 1) * VGA_COLS;
		const empty = vga_mkcell(' ',
			vga_color::BLACK, vga_color::LIGHT_GREY);
		state.cells[..last_row] = state.cells[VGA_COLS..VGA_COLS + last_row];
		for (let i = last_row; i < VGA_ROWS * VGA_COLS; i += 1) {
			state.cells[i] = empty;
		};
		state.row -= 1;
	};
};

fn vga_write(state: *log::logger, buf: const []u8) void = {
	let state = state: *vga_logger;
	assert(state.write == &vga_write);
	sync::acquire(&state.lock);
	defer sync::release(&state.lock);

	for (let i = 0z; i < len(buf); i += 1) {
		vga_putc(state, buf[i]);
	};
};
