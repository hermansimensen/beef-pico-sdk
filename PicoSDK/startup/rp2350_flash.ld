/*
 * rp2350_flash.ld — Linker script for RP2350 bare-metal flash image
 *
 * RP2350 memory map:
 *   Flash XIP : 0x10000000, 2 MB  (QSPI flash, execute-in-place)
 *   SRAM      : 0x20000000, 520 KB (0x82000 bytes)
 *
 * Stack is placed at the top of SRAM and grows downward.
 */

MEMORY
{
    FLASH (rx)  : ORIGIN = 0x10000000, LENGTH = 2048K
    RAM   (rwx) : ORIGIN = 0x20000000, LENGTH = 520K
}

ENTRY(_reset_handler)

SECTIONS
{
    /* ------------------------------------------------------------------ */
    /* FLASH                                                                */
    /* ------------------------------------------------------------------ */
    .text :
    {
        KEEP(*(.vectors))           /* vector table — must be first at 0x10000000 */
        KEEP(*(.embedded_block))    /* PICOBIN IMAGE_DEF — must be within first 4KB */
        *(.text.reset_handler)      /* reset handler close to start */
        *(.text*)
        *(.rodata*)
        . = ALIGN(4);
    } > FLASH

    /* Exception unwind tables (mostly empty with RuntimeKind=Disabled) */
    .ARM.extab : { *(.ARM.extab* .gnu.linkonce.armextab.*) } > FLASH
    .ARM.exidx :
    {
        PROVIDE(__exidx_start = .);
        *(.ARM.exidx* .gnu.linkonce.armexidx.*)
        PROVIDE(__exidx_end = .);
    } > FLASH

    . = ALIGN(4);

    /* LMA anchor: tells the runtime where .data lives in flash */
    __etext = .;

    /* ------------------------------------------------------------------ */
    /* RAM (loaded from FLASH at __etext)                                  */
    /* ------------------------------------------------------------------ */
    .data : AT(__etext)
    {
        __data_start__ = .;
        *(.data*)
        *(.sdata*)
        . = ALIGN(4);
        __data_end__ = .;
    } > RAM

    .bss (NOLOAD) :
    {
        . = ALIGN(4);
        __bss_start__ = .;
        *(.bss*)
        *(COMMON)
        . = ALIGN(4);
        __bss_end__ = .;
    } > RAM

    /* Heap begins right after BSS */
    .heap (NOLOAD) :
    {
        __heap_start__ = .;
        . = ALIGN(4);
    } > RAM

    /* ------------------------------------------------------------------ */
    /* Stack                                                                */
    /* ------------------------------------------------------------------ */
    __StackTop   = ORIGIN(RAM) + LENGTH(RAM);   /* 0x20082000 */
    __StackLimit = __StackTop - 8192;           /* 8 KB stack */
    PROVIDE(__stack = __StackTop);

    /* Discard sections that bloat flash but aren't needed at runtime.
     * .debug* is intentionally kept — it lives in ELF-only sections and
     * never appears in the flash image, but GDB needs it for source-level debug. */
    /DISCARD/ :
    {
        *(.eh_frame)
        *(.note*)
        *(.comment)
    }
}
