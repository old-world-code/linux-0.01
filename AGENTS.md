# Linux 0.01

- Preserve Linus's original source and Makefile spelling, spacing, and layout.
  Change existing lines only when the modern build or runtime requires it.
  Translate assembly syntax as needed for GNU as.
- Keep the kernel and bundled programs on the 32-bit i386 ABI. The kernel's
  original startup and paging code require a flat payload at physical
  address zero. Keep the ELF link layout in `tools/kernel.ld` and the BIOS
  loader in `boot/boot.s` in agreement.
- Build the Minix v1 root from source using `tools/mkroot.py`. Keep the
  image rootless and self-contained. The bundled programs use the kernel's
  ZMAGIC a.out ABI.
- Build with `make` and `make iso`. Boot both outputs in QEMU with 8 MiB
  of RAM and exercise the console shell, including a filesystem read.
  Keep the ISO's El Torito floppy mode compatible with the raw image.
- `make efi` wraps the same kernel for the Lemur Pro. Keep the framebuffer
  and font handoff in the spare page at 0x3000 and test through systemd-boot.
