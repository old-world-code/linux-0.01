/* The a.out wrapper loads this flat payload at zero and enters it there. */
ENTRY(_start)
SECTIONS
{
	. = 0;
	.payload : {
		*(.text.start)
		*(.text .text.*)
		*(.rodata .rodata.*)
		*(.data .data.*)
		*(.bss .bss.* COMMON)
	}
	/DISCARD/ : { *(.comment .note* .eh_frame*) }
}
