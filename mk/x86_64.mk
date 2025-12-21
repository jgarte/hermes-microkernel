# SMP bootstrap
arch/main/+x86_64/ap_bootstrap.o: arch/main/+x86_64/ap_bootstrap.S
	$(AS) -o $@ $<

target/hermes: arch/main/+x86_64/ap_bootstrap.o

# Legacy boot support
ifeq ($(ENABLE_LEGACY),1)

MULTIBOOT_SOURCES != echo boot/multiboot/*.s

boot/multiboot/sysboot.mb: $(MULTIBOOT_SOURCES) $(HARE_SOURCES)
	make -C $(ROOT)/boot/multiboot/

clean-boot-legacy:
	make -C $(ROOT)/boot/multiboot/ clean

clean: clean-boot-legacy
.PHONY: clean-boot-legacy

ISO_TARGETS+=target/iso/sysboot.mb
ISO_TARGETS+=target/iso/syslinux.cfg
ISO_TARGETS+=target/iso/mboot.c32
ISO_TARGETS+=target/iso/ldlinux.c32
ISO_TARGETS+=target/iso/libcom32.c32
ISO_TARGETS+=target/iso/isolinux.bin

MKISOFSFLAGS+=\
	-isohybrid-mbr $(SYSLINUX)/isohdpfx.bin \
	-eltorito-boot isolinux.bin \
	-eltorito-catalog boot.cat  \
	-no-emul-boot \
	-boot-load-size 4 \
	-boot-info-table

MBR=$(SYSLINUX)/mbr.bin

target/iso/%.c32: $(SYSLINUX)/%.c32
	@$(MKDIR)
	cp $< $@

target/iso/%.bin: $(SYSLINUX)/%.bin
	@$(MKDIR)
	cp $< $@

target/iso/syslinux.cfg: boot/multiboot/syslinux.cfg
	@$(MKDIR)
	cp $< $@

target/iso/sysboot.mb: boot/multiboot/sysboot.mb
	@$(MKDIR)
	cp $< $@

else

MBR=/dev/null

endif

# EFI support
ifeq ($(ENABLE_EFI),1)

ifeq ($(ENABLE_LEGACY),1)

# Prepare dual EFI/legacy boot ISO
MKISOFSFLAGS+=\
	-eltorito-alt-boot \
	-e EFI/isoboot.img \
	-no-emul-boot \
	-isohybrid-gpt-basdat

else

# EFI only
MKISOFSFLAGS+=\
	-efi-boot-part \
	--efi-boot-image \
	-e EFI/isoboot.img \
	-no-emul-boot

endif

endif

include $(ROOT)/mk/iso.mk

# qemu targets
QEMUARGS=$(QEMUFLAGS) -m 1G -no-reboot \
	 -device isa-debug-exit

#QEMUARGS+=-d int,cpu_reset

ifeq ($(PREFER_EFI),0)

QEMUARGS+=\
	-drive file=target/hermes.iso,format=raw

else

QEMUARGS+=\
	-L $(OVMF) -bios $(OVMF_FILE) \
	-cdrom target/hermes.iso

endif

QEMU_TARGETS=target/hermes.iso

check: $(QEMU_TARGETS)
	./scripts/qemu-isa-exit qemu-system-$(QEMUARCH) $(QEMUARGS) \
		-smp $(NCPU) \
		-display none \
		-serial stdio

check-kvm: $(QEMU_TARGETS)
	./scripts/qemu-isa-exit qemu-system-$(QEMUARCH) $(QEMUARGS) \
		-smp $(NCPU) \
		-enable-kvm \
		-display none \
		-serial stdio

check-nosmp: $(QEMU_TARGETS)
	./scripts/qemu-isa-exit qemu-system-$(QEMUARCH) $(QEMUARGS) \
		-display none \
		-serial stdio

check-nosmp-kvm: $(QEMU_TARGETS)
	./scripts/qemu-isa-exit qemu-system-$(QEMUARCH) $(QEMUARGS) \
		-enable-kvm \
		-display none \
		-serial stdio

check-gfx: $(QEMU_TARGETS)
	./scripts/qemu-isa-exit qemu-system-$(QEMUARCH) $(QEMUARGS) \
		-smp $(NCPU) \
		-display sdl \
		-serial stdio

check-gdb: $(QEMU_TARGETS)
	./scripts/qemu-isa-exit qemu-system-$(QEMUARCH) $(QEMUARGS) -s -S \
		-smp $(NCPU) \
		-display none \
		-serial stdio

gdbc:
	gdb -x gdb.cmd

.PHONY: run check gdb check-gdb gdbc
