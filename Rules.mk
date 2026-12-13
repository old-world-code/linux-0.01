CC = gcc
AS = as
LD = ld
AR = ar

.DELETE_ON_ERROR:

CFLAGS = -Wall -O1
I386_CFLAGS = -m32 -march=i386 -std=gnu89 -ffreestanding -fno-pic -fno-pie \
	-fno-stack-protector -fno-asynchronous-unwind-tables -fno-unwind-tables \
	-mpreferred-stack-boundary=2 -fomit-frame-pointer
KERNEL_CFLAGS = $(I386_CFLAGS) -fleading-underscore -fcommon \
	-fno-strict-aliasing -fno-delete-null-pointer-checks
CPP = $(CC) -E -nostdinc -I$(INCLUDE)

.c.o:
	$(CC) $(CPPFLAGS) $(CFLAGS) $(KERNEL_CFLAGS) -nostdinc -I$(INCLUDE) \
		-MMD -MP -c -o $@ $<

.c.s:
	$(CC) $(CPPFLAGS) $(CFLAGS) $(KERNEL_CFLAGS) -nostdinc -I$(INCLUDE) -S -o $@ $<

.s.o:
	$(AS) --32 $(ASFLAGS) -o $@ $<
