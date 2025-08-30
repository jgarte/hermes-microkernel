ZLIB_DIR=$(ROOT)/vendor/zlib-1.3.1/
ZLIB_OBJ != find $(ZLIB_DIR) -name '*.c' -or -name '*.h'

$(ZLIB_DIR)/libz.a: $(ZLIB_OBJ)
	cd $(ZLIB_DIR) && CHOST=$(EFI_TRIPLET) \
		./configure --static --solo
	make -C $(ZLIB_DIR)

LIBZ_TARGET=$(ZLIB_DIR)/libz.a
LIBZ=-L$(ZLIB_DIR) -lz

clean-zlib:
	make -C $(ZLIB_DIR) clean || true

clean: clean-zlib
