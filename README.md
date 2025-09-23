# Hermes

An experimental microkernel aimed to replace [Helios].

[Helios]: https://sr.ht/~sircmpwn/helios

## Building

Install the dependencies necessary for your desired build configuration.

### Dependencies

Dependencies common to all targets:

- An up-to-date Hare toolchain
- binutils (for your target)

**Additional dependencies (x86_64)**:

- binutils x86\_64-\*
- xorriso

For EFI boot:

- gcc x86\_64-w64-mingw32

For legacy boot:

- syslinux

**Additional dependencies (debugging)**:

- qemu-system-$target
- gdb (or gdb-multiarch if cross compiling)
- edk2's OVMF for qemu (EFI only)

### Configuring Hermes

To build Hermes, copy `config/$target.def.mk` to config.mk and edit it according
to your desired configuration.

### Building Hermes

Run `make` to build the kernel and the bootloader(s) for your target.

### Running Hermes

**Running Hermes in a virtual machine**

Run `make nographic` to boot Hermes in qemu with a serial console attached to
stdin/stdout. `make nographic-gdb` will run the same configuration but pause for
the gdb debugger to attach to the virtual machine; `make gdbc` in a second
terminal will perform this step. `make run` will boot a virtual machine with a
display attached (emulated in an SDL window).
