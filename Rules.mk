.DELETE_ON_ERROR:

I386_CFLAGS	=-m32 -march=i386 -std=gnu89 -ffreestanding -fno-pic -fno-pie \
	-fno-stack-protector -fno-asynchronous-unwind-tables -fno-unwind-tables \
	-mpreferred-stack-boundary=2 -fomit-frame-pointer
KERNEL_CFLAGS	=$(I386_CFLAGS) -fleading-underscore -fcommon \
	-fno-strict-aliasing -fno-delete-null-pointer-checks
