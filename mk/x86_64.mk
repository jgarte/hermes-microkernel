# Toolchain configs
HAREARCH = x86_64
QBEARCH = amd64_sysv
QEMUARCH = x86_64
QEMUFLAGS = -cpu qemu64,fsgsbase

# EFI support
ifeq ($(ENABLE_EFI),1)

EFI_SOURCES != find $(ROOT)/boot/efi/ -name '*.c'
boot/efi/bootx64.efi: $(EFI_SOURCES)
	make -C boot/efi

$(SYSROOT): $(SYSROOT)/boot/EFI/boot/bootx64.efi

BOOT_EFI=boot/efi/bootx64.efi

endif
