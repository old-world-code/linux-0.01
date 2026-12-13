# Makefile for Linux 0.01.

.DEFAULT_GOAL := all

INCLUDE = include
include Rules.mk

OBJCOPY ?= objcopy
PYTHON ?= python3
QEMU ?= qemu-system-i386
MKISOFS ?= $(if $(shell command -v mkisofs),mkisofs,xorriso -as mkisofs)

ARCHIVES = kernel/kernel.o mm/mm.o fs/fs.o
LIBS = lib/lib.a
SYSTEM_OBJS = boot/head.o init/main.o $(ARCHIVES) $(LIBS) boot/rootfs.o
USER_BINS = user/sh.bin user/update.bin
USER_OBJS = $(USER_BINS:.bin=.o)

.PHONY: all iso qemu clean backup dep FORCE
all: Image

Image: boot/boot tools/system.bin
	cat $^ > $@
	truncate -s 1440K $@

iso: linux-0.01.iso

linux-0.01.iso: Image
	$(MKISOFS) -o $@ -V LINUX_0_01 -b boot.img -c boot.cat -graft-points boot.img=Image

qemu: Image
	$(QEMU) -machine pc -m 8M -boot a -drive file=Image,format=raw,if=floppy,readonly=on $(QEMUFLAGS)

boot/boot: boot/boot.s tools/system.bin
	$(AS) --32 $(ASFLAGS) --defsym SYSSECTORS=$$((($$(wc -c < tools/system.bin) + 511) / 512)) -o boot/boot.o $<
	$(LD) -m elf_i386 -Ttext 0 -e 0 -o boot/boot.elf boot/boot.o
	$(OBJCOPY) -O binary -j .text boot/boot.elf $@

tools/system.bin: tools/system
	$(OBJCOPY) -O binary $< $@

tools/system: $(SYSTEM_OBJS) tools/kernel.ld
	$(LD) -m elf_i386 -z noexecstack $(LDFLAGS) -Map=System.map -T tools/kernel.ld -o $@ $(SYSTEM_OBJS)

boot/rootfs.o: Root.img

Root.img: tools/mkroot.py $(USER_BINS)
	$(PYTHON) $< $@ $(USER_BINS)

$(USER_BINS): %.bin: %.o user/user.ld
	$(LD) -m elf_i386 $(LDFLAGS) -T user/user.ld --oformat=binary -o $@ $<

$(USER_OBJS): %.o: %.c user/syscall.h
	$(CC) $(CPPFLAGS) $(CFLAGS) $(I386_CFLAGS) -nostdinc -Iinclude -MMD -MP -c -o $@ $<

kernel/kernel.o: FORCE
	$(MAKE) -C kernel

mm/mm.o: FORCE
	$(MAKE) -C mm

fs/fs.o: FORCE
	$(MAKE) -C fs

lib/lib.a: FORCE
	$(MAKE) -C lib

clean:
	rm -f Image Root.img linux-0.01.iso System.map tmp_make boot/boot core
	rm -f init/*.o init/*.d boot/*.o boot/boot.elf tools/system tools/system.bin tools/build user/*.o user/*.d user/*.bin
	$(MAKE) -C mm clean
	$(MAKE) -C fs clean
	$(MAKE) -C kernel clean
	$(MAKE) -C lib clean

-include init/main.d $(USER_OBJS:.o=.d)

backup: clean
	(cd .. ; tar cf - linux | compress16 - > backup.Z)
	sync

dep:
	sed '/\#\#\# Dependencies/q' < Makefile > tmp_make
	(for i in init/*.c;do echo -n "init/";$(CPP) -M $$i;done) >> tmp_make
	cp tmp_make Makefile
	$(MAKE) -C fs dep
	$(MAKE) -C kernel dep
	$(MAKE) -C mm dep

### Dependencies:
init/main.o : init/main.c include/unistd.h include/sys/stat.h \
  include/sys/types.h include/sys/times.h include/sys/utsname.h \
  include/utime.h include/time.h include/linux/tty.h include/termios.h \
  include/linux/sched.h include/linux/head.h include/linux/fs.h \
  include/linux/mm.h include/asm/system.h include/asm/io.h include/stddef.h \
  include/stdarg.h include/fcntl.h 
