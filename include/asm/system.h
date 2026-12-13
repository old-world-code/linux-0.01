#define move_to_user_mode() \
__asm__ ("movl %%esp,%%eax\n\t" \
	"pushl $0x17\n\t" \
	"pushl %%eax\n\t" \
	"pushfl\n\t" \
	"pushl $0x0f\n\t" \
	"pushl $1f\n\t" \
	"iret\n" \
	"1:\tmovl $0x17,%%eax\n\t" \
	"movw %%ax,%%ds\n\t" \
	"movw %%ax,%%es\n\t" \
	"movw %%ax,%%fs\n\t" \
	"movw %%ax,%%gs" \
	:::"ax","memory")

#define sti() __asm__ volatile ("sti":::"memory")
#define cli() __asm__ volatile ("cli":::"memory")
#define nop() __asm__ ("nop"::)

#define iret() __asm__ ("iret"::)

#define _set_gate(gate_addr,type,dpl,addr) do { \
	unsigned long offset = (unsigned long) (addr); \
	(gate_addr)->a = 0x00080000 | (offset & 0xffff); \
	(gate_addr)->b = (offset & 0xffff0000) | 0x8000 | \
		((dpl) << 13) | ((type) << 8); \
} while (0)

#define set_intr_gate(n,addr) \
	_set_gate(&idt[n],14,0,addr)

#define set_trap_gate(n,addr) \
	_set_gate(&idt[n],15,0,addr)

#define set_system_gate(n,addr) \
	_set_gate(&idt[n],15,3,addr)

#define _set_seg_desc(gate_addr,type,dpl,base,limit) {\
	*(gate_addr) = ((base) & 0xff000000) | \
		(((base) & 0x00ff0000)>>16) | \
		((limit) & 0xf0000) | \
		((dpl)<<13) | \
		(0x00408000) | \
		((type)<<8); \
	*((gate_addr)+1) = (((base) & 0x0000ffff)<<16) | \
		((limit) & 0x0ffff); }

#define _set_tssldt_desc(desc,addr,type) do { \
	unsigned long base = (unsigned long) (addr); \
	(desc)->a = (base << 16) | 104; \
	(desc)->b = (base & 0xff000000) | ((base >> 16) & 0xff) | \
		((type) << 8); \
} while (0)

#define set_tss_desc(n,addr) _set_tssldt_desc((n),addr,0x89)
#define set_ldt_desc(n,addr) _set_tssldt_desc((n),addr,0x82)
