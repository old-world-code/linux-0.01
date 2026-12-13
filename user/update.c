#include "syscall.h"
#include <signal.h>

void _start(void) __attribute__((section(".text.start")));

void _start(void)
{
	/* An ignored alarm wakes pause without terminating update. */
	system_call(__NR_signal, SIGALRM, (long) SIG_IGN, 0);
	for (;;) {
		system_call(__NR_sync, 0, 0, 0);
		system_call(__NR_alarm, 30, 0, 0);
		system_call(__NR_pause, 0, 0, 0);
	}
}
