OUTPUT_FORMAT(elf32-i386)
OUTPUT_ARCH(i386)
ENTRY(_pg_dir)

PHDRS
{
	text PT_LOAD FLAGS(5);
	data PT_LOAD FLAGS(6);
}

SECTIONS
{
	/* head.s must be first, at the page directory's physical address. */
	. = 0;
	.text : { boot/head.o(.text) *(.text .text.*) } :text
	.rodata : { *(.rodata .rodata.*) } :text
	.data : { *(.data .data.*) } :data
	ASSERT(. <= 0x80000, "Kernel exceeds the boot sector's 512 KiB load limit")

	.bss : {
		_bss_start = .;
		*(.bss .bss.* COMMON)
		. = ALIGN(4);
		_end = .;
	} :data
	ASSERT(_end <= 0x90000, "Kernel BSS overlaps the relocated boot sector")

	/DISCARD/ : { *(.note.*) *(.comment) }
}
