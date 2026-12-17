#
# Makefile for linux.
# If you don't have '-mstring-insns' in your gcc (and nobody but me has :-)
# remove them from the CFLAGS defines.
#

AS	=as
LD	=ld
LDFLAGS	=-s -x
CC	=gcc
CFLAGS	=-Wall -O -fstrength-reduce -fomit-frame-pointer
CPP	=gcc -E -nostdinc -Iinclude
OBJCOPY	?=objcopy
PYTHON	?=python3
QEMU	?=qemu-system-i386
MKISOFS	?=$(if $(shell command -v mkisofs),mkisofs,xorriso -as mkisofs)
EFI	?=$(shell nix-build '<nixpkgs>' -A gnu-efi --no-out-link)
FONT	?=/run/current-system/sw/share/consolefonts/default8x16.psfu.gz

include Rules.mk

ARCHIVES=kernel/kernel.o mm/mm.o fs/fs.o
LIBS	=lib/lib.a
USER_BINS=user/sh.bin user/update.bin
USER_OBJS=$(USER_BINS:.bin=.o)

.c.s:
	$(CC) $(CPPFLAGS) $(CFLAGS) $(KERNEL_CFLAGS) \
	-nostdinc -Iinclude -S -o $*.s $<
.s.o:
	$(AS) --32 $(ASFLAGS) -c -o $*.o $<
.c.o:
	$(CC) $(CPPFLAGS) $(CFLAGS) $(KERNEL_CFLAGS) -MMD -MP \
	-nostdinc -Iinclude -c -o $*.o $<

all:	Image

Image: boot/boot tools/system.bin
	cat boot/boot tools/system.bin > Image
	truncate -s 1440K Image
	sync

boot/head.o: boot/head.s

tools/system:	boot/head.o init/main.o \
		$(ARCHIVES) $(LIBS) boot/rootfs.o tools/kernel.ld
	$(LD) -m elf_i386 -z noexecstack $(LDFLAGS) -M -T tools/kernel.ld \
	boot/head.o init/main.o \
	$(ARCHIVES) \
	$(LIBS) \
	boot/rootfs.o \
	-o tools/system > System.map

tools/system.bin: tools/system
	$(OBJCOPY) -O binary tools/system tools/system.bin

kernel/kernel.o: FORCE
	(cd kernel; make)

mm/mm.o: FORCE
	(cd mm; make)

fs/fs.o: FORCE
	(cd fs; make)

lib/lib.a: FORCE
	(cd lib; make)

boot/boot:	boot/boot.s tools/system.bin
	$(AS) --32 $(ASFLAGS) --defsym \
		SYSSECTORS=$$((($$(wc -c < tools/system.bin) + 511) / 512)) -o boot/boot.o boot/boot.s
	$(LD) -m elf_i386 -Ttext 0 -e 0 -s -o boot/boot.elf boot/boot.o
	$(OBJCOPY) -O binary -j .text boot/boot.elf boot/boot

boot/rootfs.o: Root.img

Root.img: tools/mkroot.py $(USER_BINS)
	$(PYTHON) tools/mkroot.py Root.img $(USER_BINS)

$(USER_BINS): %.bin: %.o user/user.ld
	$(LD) -m elf_i386 $(LDFLAGS) -T user/user.ld --oformat=binary -o $@ $<

$(USER_OBJS): %.o: %.c user/syscall.h
	$(CC) $(CPPFLAGS) $(CFLAGS) $(I386_CFLAGS) \
	-nostdinc -Iinclude -MMD -MP -c -o $@ $<

iso: linux-0.01.iso

linux-0.01.iso: Image
	$(MKISOFS) -o linux-0.01.iso -V LINUX_0_01 -b boot.img -c boot.cat \
		-graft-points boot.img=Image

efi: linux-0.01.efi

linux-0.01.efi: boot/efi.c boot/enter.s tools/system.bin $(FONT)
	gzip -dc $(FONT) > boot/font
	$(AS) --64 -o boot/enter.o boot/enter.s
	$(CC) -Os -ffreestanding -fpic -fno-stack-protector -mno-red-zone \
		-DGNU_EFI_USE_MS_ABI -I$(EFI)/include/efi -c -o boot/efi.o boot/efi.c
	$(LD) -shared -Bsymbolic -z noexecstack -L$(EFI)/lib -T elf_x86_64_efi.lds \
		-l:crt0-efi-x86_64.o boot/efi.o boot/enter.o -lgnuefi -lefi -o boot/efi.so
	$(OBJCOPY) -j .text -j .data -j .rodata -j .reloc -j .dynamic -j .rela \
		-O efi-app-x86_64 boot/efi.so $@

qemu: Image
	$(QEMU) -machine pc -m 8M -boot a \
		-drive file=Image,format=raw,if=floppy,readonly=on $(QEMUFLAGS)

.PHONY: all iso efi qemu clean backup dep FORCE

clean:
	rm -f linux-0.01.efi boot/efi.so boot/font
	rm -f Image System.map tmp_make boot/boot core
	rm -f init/*.o boot/*.o tools/system tools/build
	rm -f Root.img linux-0.01.iso init/*.d boot/boot.elf tools/system.bin \
		user/*.o user/*.d user/*.bin
	(cd mm;make clean)
	(cd fs;make clean)
	(cd kernel;make clean)
	(cd lib;make clean)

backup: clean
	(cd .. ; tar cf - linux | compress16 - > backup.Z)
	sync

dep:
	sed '/\#\#\# Dependencies/q' < Makefile > tmp_make
	(for i in init/*.c;do echo -n "init/";$(CPP) -M $$i;done) >> tmp_make
	cp tmp_make Makefile
	(cd fs; make dep)
	(cd kernel; make dep)
	(cd mm; make dep)

-include init/main.d $(USER_OBJS:.o=.d)

### Dependencies:
init/main.o : init/main.c include/unistd.h include/sys/stat.h \
  include/sys/types.h include/sys/times.h include/sys/utsname.h \
  include/utime.h include/time.h include/linux/tty.h include/termios.h \
  include/linux/sched.h include/linux/head.h include/linux/fs.h \
  include/linux/mm.h include/asm/system.h include/asm/io.h include/stddef.h \
  include/stdarg.h include/fcntl.h 


.PHONY: db
db: ; @cat -- README.md
