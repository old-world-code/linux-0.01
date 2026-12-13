INCLUDE = ../include
include ../Rules.mk

OBJS	= memory.o page.o

all: mm.o

mm.o: $(OBJS)
	$(LD) -m elf_i386 $(LDFLAGS) -r -o mm.o $(OBJS)

clean:
	rm -f core *.o *.a *.d tmp_make
	for i in *.c;do rm -f `basename $$i .c`.s;done

dep:
	sed '/\#\#\# Dependencies/q' < Makefile > tmp_make
	(for i in *.c;do $(CPP) -M $$i;done) >> tmp_make
	cp tmp_make Makefile

-include $(OBJS:.o=.d)

### Dependencies:
memory.o : memory.c ../include/signal.h ../include/sys/types.h \
  ../include/linux/config.h ../include/linux/head.h ../include/linux/kernel.h \
  ../include/asm/system.h 
