@ crt0.s — ARM Cortex-M33 startup for RP2350 (Pico 2W), no SDK dependencies
@ Assembled with: arm-none-eabi-as -mcpu=cortex-m33 -mthumb

    .syntax unified
    .cpu    cortex-m33
    .thumb

@ ============================================================
@ VECTOR TABLE — must be the very first thing in flash (0x10000000)
@ ============================================================
    .section .vectors, "a"
    .align 2
    .global __vectors
__vectors:
    .word   __StackTop              @ MSP: loaded by hardware before Reset fires
    .word   _reset_handler + 1      @ Reset (Thumb bit set)
    .word   _isr_default + 1        @ NMI
    .word   _isr_default + 1        @ HardFault
    .word   _isr_default + 1        @ MemManage (M33)
    .word   _isr_default + 1        @ BusFault  (M33)
    .word   _isr_default + 1        @ UsageFault (M33)
    .word   _isr_default + 1        @ SecureFault (M33)
    .word   0                       @ Reserved
    .word   0                       @ Reserved
    .word   0                       @ Reserved
    .word   _isr_default + 1        @ SVCall
    .word   _isr_default + 1        @ DebugMonitor (M33)
    .word   0                       @ Reserved
    .word   _isr_default + 1        @ PendSV
    .word   _isr_default + 1        @ SysTick
    @ IRQ 0..51 (RP2350 has 52 external IRQs)
    .rept 52
    .word   _isr_default + 1
    .endr

@ ============================================================
@ RP2350 PICOBIN IMAGE_DEF block
@
@ The RP2350 ROM bootloader scans the first 4096 bytes of flash
@ for a valid PICOBIN block (bounded by START and END markers).
@ Without this block the chip refuses to run the image.
@
@ Block layout (20 bytes total = 5 words):
@   [0] 0xffffded3            START marker
@   [1] IMAGE_TYPE item       type=0x42, size=1 word, value=0x1021
@   [2] LAST item header      type=0xFF, size=1 (hword LE), pad=0x00
@   [3] link = 0              next-block offset (0 = single-block loop)
@   [4] 0xab123579            END marker
@
@ IMAGE_TYPE value 0x1021:
@   bits[3:0]  = 1  → EXE (executable)
@   bits[5:4]  = 2  → EXE_SECURITY_S (ARM Secure)
@   bits[10:8] = 0  → ARM CPU
@   bits[14:12]= 1  → RP2350 chip
@
@ LAST item size field = (total_block_bytes - 16) / 4
@   = (20 - 16) / 4 = 1  (counts words between LAST header and END marker)
@ ============================================================
    .section .embedded_block, "a"
    .align 2
    .global embedded_block
embedded_block:
    .word   0xffffded3              @ PICOBIN_BLOCK_MARKER_START

    @ IMAGE_TYPE item (1BS: 1-byte-size item)
    .byte   0x42                    @ item type = PICOBIN_BLOCK_ITEM_1BS_IMAGE_TYPE
    .byte   0x01                    @ size = 1 word of payload
    .hword  0x1021                  @ IMAGE_TYPE: EXE | ARM | RP2350 | Secure

    @ LAST item (2BS: 2-byte-size item) — terminates the block
    .byte   0xFF                    @ item type = PICOBIN_BLOCK_ITEM_2BS_LAST
    .hword  (embedded_block_end - embedded_block - 16) / 4   @ size = 1
    .byte   0x00                    @ padding

    .word   0x00000000              @ link: next-block offset (0 = loop to self)
    .word   0xab123579              @ PICOBIN_BLOCK_MARKER_END
embedded_block_end:

@ ============================================================
@ RESET HANDLER
@ ============================================================
    .section .text.reset_handler, "ax"
    .thumb_func
    .global _reset_handler
    .type   _reset_handler, %function
_reset_handler:
    @ Hardware has already loaded __StackTop into MSP from the vector table.
    @
    @ Safety: spin core 1 here so it never touches memory we're about to init.
    @ SIO_CPUID is at SIO_BASE + 0x000. Core 0 reads 0, core 1 reads 1.
    ldr     r0, =0xD0000000
    ldr     r0, [r0]
    cbz     r0, .Lcore0
.Lspin:
    b       .Lspin                  @ core 1: hang forever

.Lcore0:
    @ ---- Copy initialised data from flash (LMA) to RAM (VMA) ----
    ldr     r1, =__etext            @ source: LMA of .data in flash
    ldr     r2, =__data_start__     @ dest: VMA in RAM
    ldr     r3, =__data_end__
    b       .Lcopy_test
.Lcopy_loop:
    ldr     r0, [r1], #4
    str     r0, [r2], #4
.Lcopy_test:
    cmp     r2, r3
    blo     .Lcopy_loop

    @ ---- Zero .bss ----
    ldr     r1, =__bss_start__
    ldr     r2, =__bss_end__
    movs    r0, #0
    b       .Lzero_test
.Lzero_loop:
    str     r0, [r1], #4
.Lzero_test:
    cmp     r1, r2
    blo     .Lzero_loop

    @ ---- Jump to Beef entry point (C-linkage "main" from Program.bf) ----
    bl      main

    @ main returned — hang
.Lhang:
    bkpt    #0
    b       .Lhang

@ ============================================================
@ DEFAULT / WEAK EXCEPTION HANDLER
@ ============================================================
    .thumb_func
    .global _isr_default
    .type   _isr_default, %function
_isr_default:
    bkpt    #0
    b       _isr_default

@ ============================================================
@ AEABI UNWIND STUB
@ Beef objects reference __aeabi_unwind_cpp_pr0 even with no
@ exceptions. --gc-sections dead-strips it, but the linker still
@ needs the symbol defined to succeed.
@ ============================================================
    .section .text.aeabi_unwind, "ax"
    .thumb_func
    .global __aeabi_unwind_cpp_pr0
    .type   __aeabi_unwind_cpp_pr0, %function
__aeabi_unwind_cpp_pr0:
    bx      lr

@ ============================================================
@ MALLOC / FREE STUBS
@ AllocType = "CRT" in BeefSpace maps Internal.Malloc/Free to these
@ names. Program.bf never allocates, so stubs that return NULL / no-op
@ are sufficient to satisfy the linker.
@ ============================================================
    .section .text.malloc_stub, "ax"
    .thumb_func
    .global malloc
    .type   malloc, %function
malloc:
    movs    r0, #0
    bx      lr

    .thumb_func
    .global free
    .type   free, %function
free:
    bx      lr

    .thumb_func
    .global realloc
    .type   realloc, %function
realloc:
    movs    r0, #0
    bx      lr

@ Non-executable stack marker (must be in its own section at end of file)
    .section .note.GNU-stack, "", %progbits
