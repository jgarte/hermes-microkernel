include $(ROOT)/config.mk
include $(ROOT)/mk/$(ARCH).conf.mk

MKISOFSFLAGS=
ISO_TARGETS=

HAREPATH=$(ROOT)
HAREFLAGS=-a$(HAREARCH) -T^+$(HAREARCH) -RF
HAREBUILD=HAREPATH=$(HAREPATH) $(HARE) build $(HAREFLAGS)

# Build macros
MKDIR=mkdir -p $$(dirname $@)
