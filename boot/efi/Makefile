ROOT=../../
include $(ROOT)/mk/conf.mk
all: boot$(EFI_ARCH).efi

CFLAGS=-ffreestanding -Iinclude/ -Izlib/ \
       -Wall -Wextra -Wpedantic -Werror
LDFLAGS=-nostdlib -Wl,-dll -shared -Wl,--subsystem,10 -e efi_main
ZLIB_CFLAGS=$(CFLAGS) \
	-DNO_STRERROR \
	-D_LARGEFILE64_SOURCE=1

all: boot$(EFI_ARCH).efi

src/%.o: src/%.c include/* include/efi/*
	$(EFI_CC) $(CFLAGS) -c -o $@ $<

zlib/%.o: zlib/%.c include/* zlib/*.h
	$(EFI_CC) $(ZLIB_CFLAGS)  -c -o $@ $<

BOOT_OBJ=\
	src/assert.o \
	src/bprintf.o \
	src/fs.o \
	src/gop.o \
	src/guids.o \
	src/load.o \
	src/main.o \
	src/modules.o \
	src/mmap.o \
	src/mmu.o \
	src/string.o \
	src/wstr.o \
	zlib/adler32.o \
	zlib/crc32.o \
	zlib/deflate.o \
	zlib/infback.o \
	zlib/inffast.o \
	zlib/inflate.o \
	zlib/inftrees.o \
	zlib/trees.o \
	zlib/zutil.o \
	zlib/compress.o \
	zlib/uncompr.o

boot$(EFI_ARCH).efi: $(BOOT_OBJ)
	$(EFI_LD) $(LDFLAGS) -o $@ $(BOOT_OBJ) $(LIBZ)

clean:
	rm -f src/*.o boot$(EFI_ARCH).efi

.PHONY: all clean
