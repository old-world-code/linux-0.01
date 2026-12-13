# Linux 0.01

Build on x86-64 Linux with GNU Make, GCC with 32-bit code generation, GNU
binutils, and Python 3. The build needs no 32-bit host libraries or root
privileges.

```sh
make
make qemu
```

`make` creates `Image`. `make qemu` boots it as a floppy with
`qemu-system-i386` and opens a VGA console with 8 MiB of guest RAM. At the
`#` prompt, try `help`, `ls /`, and `cat /README`. The original Finnish
keyboard layout uses Shift+7 for `/` on a US keyboard.

## Bootable ISO

Install `mkisofs` or `xorriso` and run these commands to build and boot the ISO.

```sh
make iso
qemu-system-i386 -machine pc -m 8M -boot d -cdrom linux-0.01.iso
```

The ISO boots through El Torito floppy emulation. For a physical x86 machine,
burn the ISO as an image and select the optical drive in legacy BIOS or CSM
mode. The kernel expects a VGA text console and PS/2-compatible keyboard
input. UEFI-only machines can run it in QEMU.

`Image` also boots as a raw disk under a legacy BIOS with extended disk
reads. On firmware with legacy USB disk boot, write `Image` as a raw image
to a spare USB drive. This command tries disk boot in QEMU with a temporary
disk overlay.

```sh
qemu-system-i386 -machine pc -m 8M -boot c -drive file=Image,format=raw,snapshot=on
```

Both formats boot a live system with a RAM-backed root by default.
Filesystem changes are lost when the machine reboots.

For persistent storage on a compatible legacy IDE machine, prepare a Minix
v1 root partition with 14-character names and the contents of `Root.img`.
Set the disk geometry in `include/linux/config.h` to match the drives.
Rebuild with the partition's device number. The original `0x0306` setting
selects the first primary partition on the second IDE drive.

```sh
make clean
make iso CPPFLAGS=-DROOT_DEV=0x0306
```

## Build contents

The kernel and bundled programs run as 32-bit x86 code. `tools/mkroot.py`
packs the compiled programs from `user/sh.c` and `user/update.c` together
with the console device into `Root.img`, a Minix v1 filesystem linked into
the kernel. Edit those sources and run `make` or `make iso` to rebuild the
media. `make clean` removes the generated files.
