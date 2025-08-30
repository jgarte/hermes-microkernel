all: sysboot.mb

ROOT=../../
include $(ROOT)/mk/conf.mk

BOOT_MULTIBOOT_SRCS != find $(ROOT)/boot/multiboot/ -type f
RT_SRCS != find $(ROOT)/rt/ -type f
MULTIBOOT_SRCS = $(BOOT_MULTIBOOT_SRCS) $(RT_SRCS)

sysboot.mb: $(MULTIBOOT_SRCS)
	$(HAREBUILD) -T+multiboot -o $@

clean:
	rm -f sysboot.mb

.PHONY: clean
