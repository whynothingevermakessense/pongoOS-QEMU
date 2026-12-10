/* pongoOS ELF linker script for QEMU */

ENTRY(start)

SECTIONS
{
    /* QEMU loads the binary at 0x800100000 */
    . = 0x800100000;
    
    .text :
    {
        *(.text.start)
        *(.text*)
        *(.rodata*)
        *(.glue_7t)
        *(.glue_7)
    }

    . = ALIGN(0x1000);
    .data :
    {
        *(.data*)
        *(.bss*)
        *(COMMON)
    }

    . = ALIGN(0x1000);
    . = ALIGN(0x1000);
    _end = .;
}