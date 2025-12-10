include $(ROOT)/config.mk
include $(ROOT)/mk/$(ARCH).conf.mk

MKISOFSFLAGS=
ISO_TARGETS=

HAREPATH=$(ROOT)
HAREFLAGS=-a$(HAREARCH) -T^+$(HAREARCH)
HAREBUILD=HAREPATH=$(HAREPATH) ASFLAGS="-g" $(HARE) build -RF $(HAREFLAGS)
HARETEST=HAREPATH=$(HAREPATH) ASFLAGS="-g" $(HARE) test $(HAREFLAGS) \
	 -R -T+user+test

# Build macros
MKDIR=mkdir -p $$(dirname $@)
