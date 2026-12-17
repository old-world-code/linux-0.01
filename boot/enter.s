/* Runs below 4 GiB, with EFI's identity mapping still in effect. */
.text
.globl startup, kernel, end, font
startup:
	leaq gdt(%rip),%rax
	pushq %rax
	pushw $kernel-gdt-1
	lgdt (%rsp)
	leaq kernel(%rip),%rsi
	leaq compat(%rip),%rax
	pushq $8
	pushq %rax
	lretq

.code32
compat:
	movl $0x11,%eax
	movl %eax,%cr0			# paging off
	movl $0xc0000080,%ecx
	rdmsr
	andl $~0x100,%eax		# clear EFER.LME
	wrmsr
	movl $0x10,%eax
	movl %eax,%cr4			# PSE for the framebuffer
	movw %ax,%ds
	movw %ax,%es
	movw %ax,%ss
	movl $0x90000,%esp
	cld
	xorl %edi,%edi
	movl $end-kernel,%ecx
	rep movsb

	# Return IRQ delivery to the 8259, with the master at vector 0x20.
	movl $0x1b,%ecx
	rdmsr
	andl $~0xc00,%eax
	wrmsr
	movb $0x11,%al
	outb %al,$0x20
	movb $0x20,%al
	outb %al,$0x21
	movb $4,%al
	outb %al,$0x21
	movb $1,%al
	outb %al,$0x21
	movb $0xff,%al
	outb %al,$0x21
	outb %al,$0xa1

	# Restore translated PS/2 scancodes and IRQ1 after firmware polling.
	call ready
	movb $0x60,%al
	outb %al,$0x64
	call ready
	movb $0x65,%al
	outb %al,$0x60
	call ready
	movb $0xf4,%al
	outb %al,$0x60
	ljmp $8,$0
ready:
	inb $0x64,%al
	testb $2,%al
	jnz ready
	testb $1,%al
	jz 1f
	inb $0x60,%al
	jmp ready
1:	ret

.align 8
gdt:	.quad 0,0x00cf9a000000ffff,0x00cf92000000ffff
kernel:	.incbin "tools/system.bin"
end:
font:	.incbin "boot/font",32,128*16
