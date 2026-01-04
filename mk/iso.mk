all: target/hermes.iso

ISO_TARGETS+=target/iso/hermes target/iso/hermes-test

ifeq ($(ENABLE_EFI),1)

EFI_PARTSZ=32M

EFI_SOURCES != find $(ROOT)/boot/efi/ -name '*.c' \
	&& find $(ROOT)/boot/efi -name '*.h'

boot/efi/boot$(EFI_ARCH).efi: $(EFI_SOURCES)
	make -C boot/efi

clean-boot-efi:
	make -C $(ROOT)/boot/efi/ clean

clean: clean-boot-efi
.PHONY: clean-boot-efi

target/iso/EFI/isoboot.img: target/hermes
target/iso/EFI/isoboot.img: boot/efi/boot$(EFI_ARCH).efi
target/iso/EFI/isoboot.img: target/hermes-test target/iso/hello
	@$(MKDIR)
	qemu-img create -f raw $@ $(EFI_PARTSZ)
	mkdosfs $@
	mmd -i $@ ::EFI
	mmd -i $@ ::EFI/boot
	mmd -i $@ ::modules
	mcopy -i $@ boot/efi/boot$(EFI_ARCH).efi ::EFI/boot/boot$(EFI_ARCH).efi
	mcopy -i $@ target/hermes ::hermes
	mcopy -i $@ target/hermes-test ::modules/00-hermes-test
	mcopy -i $@ target/iso/hello ::modules/01-hello

ISO_TARGETS+=target/iso/EFI/isoboot.img

endif

target/iso/hermes: target/hermes
	@$(MKDIR)
	cp $< $@

target/iso/hermes-test: target/hermes-test
	@$(MKDIR)
	cp $< $@

target/iso/hello:
	@$(MKDIR)
	echo "Hello world" >target/iso/hello

target/hermes.iso: $(ISO_TARGETS)
	@$(MKDIR)
	mkisofs -o $@ $(MKISOFSFLAGS) \
		-full-iso9660-filenames \
		-joliet \
		-rational-rock \
		-sysid HERMES \
		-volid "Hermes" \
		-follow-links \
		target/iso

clean-target:
	rm -rf target

clean: clean-target
.PHONY: clean-target
