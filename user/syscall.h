#define __LIBRARY__
#include <unistd.h>

static inline int system_call(int number, long first, long second, long third)
{
	int result;

	__asm__ volatile ("int $0x80" : "=a" (result)
		: "0" (number), "b" (first), "c" (second), "d" (third)
		: "cc", "memory");
	return result;
}
