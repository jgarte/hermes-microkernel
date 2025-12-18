use boot;
use log;

export type fb_logger = struct {
	log::logger,
	buf: pixbuf,
	row: uint,
	col: uint,
	rows: uint,
	cols: uint,
};

// Initializes a framebuffer logger.
export fn init_fb_logger(state: *fb_logger, fb: *boot::bootfb) void = {
	state.write = &fb_write;
	state.cols = fb.width / FONT_WIDTH;
	state.rows = fb.height / FONT_HEIGHT;
	pixbuf_init_mapped(&state.buf, fb);
	pixbuf_clear(&state.buf);
	log::register(state);
};

fn fb_write(state: *log::logger, buf: const []u8) void = {
	let state = state: *fb_logger;

	for (let i = 0z; i < len(buf); i += 1) {
		fb_putc(state, buf[i]: rune);
	};
};

fn fb_putc(fb: *fb_logger, char: rune) void = {
	switch (char) {
	case '\n' =>
		fb.row += 1;
		fb.col = 0;
	case '\r' =>
		fb.col = 0;
	case '\t' =>
		fb.col += 8 - fb.col % 8;
	case =>
		const x = fb.col * FONT_WIDTH;
		const y = fb.row * FONT_HEIGHT;
		blitrect(&fb.buf, x, y, FONT_WIDTH, FONT_HEIGHT);
		blitchar(&fb.buf, x, y, char);
		fb.col += 1;
	};
	if (fb.col >= fb.cols) {
		fb.col = 0;
		fb.row += 1;
	};
	if (fb.row >= fb.rows) {
		fb.row = fb.rows - 1;
		scroll(&fb.buf, FONT_HEIGHT);
	};
};
