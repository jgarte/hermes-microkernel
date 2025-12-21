ARCH = x86_64

# Sane defaults, feel free to configure:
HARE = hare
HAREC = harec
QBE = qbe
AS = $(TRIPLET)-as
LD = $(TRIPLET)-ld
OBJCOPY = $(TRIPLET)-objcopy
STRIP = $(TRIPLET)-strip
GDB = $(TRIPLET)-gdb
DTC = $(TRIPLET)-dtc

#
# Bootloader configuration
ENABLE_EFI=1
ENABLE_LEGACY=1

# 1: make check et al will boot with EFI
# 0: make check et al will boot with legacy boot
PREFER_EFI=0

#
# Number of CPU cores to boot with qemu for testing
NCPU=4

# Legacy boot configuration
# Only required if ENABLE_LEGACY=1
SYSLINUX = /usr/share/syslinux

# EFI boot configuration
# Only required if ENABLE_EFI=1
EFI_TRIPLET=x86_64-w64-mingw32
EFI_CC=$(EFI_TRIPLET)-gcc
EFI_LD=$(EFI_TRIPLET)-gcc

OVMF=/usr/share/OVMF
OVMF_FILE=OVMF.fd
