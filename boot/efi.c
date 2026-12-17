/* Load the same flat kernel as boot.s, from an x86-64 EFI application. */
#include <efi.h>

extern char startup[], kernel[], end[], font[];
static EFI_MEMORY_DESCRIPTOR map[1024];

EFI_STATUS efi_main(EFI_HANDLE image, EFI_SYSTEM_TABLE *st)
{
	EFI_BOOT_SERVICES *bs = st->BootServices;
	EFI_GUID guid = EFI_GRAPHICS_OUTPUT_PROTOCOL_GUID;
	EFI_GRAPHICS_OUTPUT_PROTOCOL *gop;
	EFI_GRAPHICS_OUTPUT_MODE_INFORMATION *mode;
	EFI_PHYSICAL_ADDRESS low = 0xffffffff;
	EFI_STATUS status;
	UINTN size, key, stride;
	UINT32 version, *screen;
	volatile UINT64 *hpet = (void *)0xfed00000;
	UINT64 ticks;

	status = bs->LocateProtocol(&guid, 0, (void **)&gop);
	if (EFI_ERROR(status))
		return status;
	mode = gop->Mode->Info;
	if (mode->PixelFormat == PixelBltOnly || !gop->Mode->FrameBufferBase ||
	    (gop->Mode->FrameBufferBase & ~0xffc00000ULL) ||
	    mode->HorizontalResolution < 640 || mode->VerticalResolution < 400 ||
	    mode->PixelsPerScanLine > 0x400000/(400*4))
		return EFI_UNSUPPORTED;

	/* EFI may have put us above 4 GiB. Stage the code and data together. */
	status = bs->AllocatePages(AllocateMaxAddress, EfiLoaderCode,
			EFI_SIZE_TO_PAGES(end-startup), &low);
	if (EFI_ERROR(status))
		return status;
	bs->CopyMem((void *)low, startup, end-startup);
	screen = (void *)(low + (kernel-startup) + 0x3000); /* _screen_info in head.s */
	screen[0] = gop->Mode->FrameBufferBase;
	screen[1] = mode->PixelsPerScanLine;
	bs->CopyMem(screen+2, font, 128*16);
	st->ConOut->ClearScreen(st->ConOut);
	do {
		size = sizeof(map);
		status = bs->GetMemoryMap(&size, map, &key, &stride, &version);
		if (EFI_ERROR(status))
			return status;
		status = bs->ExitBootServices(image, key);
	} while (status == EFI_INVALID_PARAMETER);
	if (EFI_ERROR(status))
		return status;
	__asm__ volatile ("cli" ::: "memory");

	/* The Lemur Pro can gate the PIT clock. Supply IRQ0 at 100 Hz instead. */
	ticks = 10000000000000ULL / (hpet[0] >> 32);
	hpet[0x10/8] = 0;
	hpet[0xf0/8] = 0;
	hpet[0x100/8] = 0x4c;	/* timer 0, periodic, set accumulator */
	hpet[0x108/8] = ticks;	/* first expiration */
	hpet[0x108/8] = ticks;	/* reload interval */
	hpet[0x10/8] = 3;	/* enable, legacy IRQ routing */
	((void (*)(void))low)();
	__builtin_unreachable();
}
