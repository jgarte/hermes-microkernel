use boot;
use mmu;
use rt;
use log;

export type pixbuf = struct {
	fb: *boot::bootfb,
	data: *[*]u32,
};

// Initializes a pixel buffer by memory-mapping a framebuffer into the kernel.
fn pixbuf_init_mapped(buf: *pixbuf, fb: *boot::bootfb) void = {
	log::printfln("{:x}", fb.fb_base);
	const data = mmu::phys_tokernel(fb.fb_base): *[*]u32;
	buf.data = data;
	buf.fb = fb;
};

fn pixbuf_copy(dest: *pixbuf, src: const *pixbuf) void = {
	const length = (dest.fb.stride * dest.fb.height) / size(u32);
	dest.data[..length] = src.data[..length];
};

fn pixbuf_clear(buf: *pixbuf, color: u32 = 0) void = {
	const length = (buf.fb.stride * buf.fb.height) / size(u32);
	buf.data[..length] = [color...];
};

type blit_op = enum {
	OVER,
	XOR,
	OR,
	AND,
};

fn blitop(dest: *u32, src: u32, op: blit_op) void = {
	switch (op) {
	case blit_op::OVER =>
		*dest = src;
	case blit_op::XOR =>
		*dest ^= src;
	case blit_op::OR =>
		*dest |= src;
	case blit_op::AND =>
		*dest &= src;
	};
};

fn blitchar(
	buf: *pixbuf,
	x: u32,
	y: u32,
	char: rune,
	color: u32 = 0xFFFFFFFF,
	op: blit_op = blit_op::OVER,
) void = {
	def FONT_PXWIDTH = FONT_WIDTH - FONT_HPAD;

	const wstride = buf.fb.stride / 4;

	const glyph = getchar(char);
	for (let gy = 0u32; gy < FONT_HEIGHT; gy += 1)
	for (let gx = 0u32; gx < FONT_PXWIDTH; gx += 1) {
		let pixel = &buf.data[(y + gy) * wstride + (x + gx)];
		const mask = 1 << (FONT_PXWIDTH - (gx + 1));
		if (glyph[gy] & mask != 0) {
			blitop(pixel, color, op);
		};
	};
};

fn blitrect(
	buf: *pixbuf,
	x: u32,
	y: u32,
	w: u32,
	h: u32,
	color: u32 = 0,
	op: blit_op = blit_op::OVER,
) void = {
	// TODO: this could be more efficient
	for (let gy = 0u32; gy < h; gy += 1)
	for (let gx = 0u32; gx < w + 1; gx += 1) {
		let pixel = &buf.data[(y + gy) * (buf.fb.stride / 4) + (x + gx)];
		blitop(pixel, color, op);
	};
};

fn scroll(
	buf: *pixbuf,
	pixels: u32,
) void = {
	const wstride = buf.fb.stride / size(u32);

	// Scroll buffer
	const ncopy = (buf.fb.height - pixels) * wstride;
	const start = pixels * wstride;
	rt::memmove(&buf.data[0], &buf.data[start], ncopy * size(u32));

	// Clear out last row
	const ncopy = pixels * wstride;
	const start = (buf.fb.height - pixels) * wstride;
	rt::memset(&buf.data[start], 0, ncopy * size(u32));
};
