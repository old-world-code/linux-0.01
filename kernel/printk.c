/*
 * When in kernel-mode, we cannot use printf, as fs is liable to
 * point to 'interesting' things. Make a printf with fs-saving, and
 * all is well.
 */
#include <stdarg.h>
#include <stddef.h>

#include <linux/kernel.h>

extern int tty_write(unsigned minor, char *buf, int count);

static char buf[1024];

int printk(const char *fmt, ...)
{
	va_list args;
	int i;
	unsigned short fs;

	va_start(args, fmt);
	i=vsprintf(buf,fmt,args);
	va_end(args);
	__asm__ volatile ("movw %%fs,%0; push %%ds; pop %%fs"
		: "=r" (fs) : : "memory");
	tty_write(0, buf, i);
	__asm__ volatile ("movw %0,%%fs" : : "r" (fs) : "memory");
	return i;
}
