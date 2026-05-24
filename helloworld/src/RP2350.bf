namespace helloworld;

using System;

/// RP2350 memory-mapped peripheral register addresses.
/// All registers are 32-bit. Reads and writes use direct pointer dereference.
///
/// Atomic aliases (RP2350 feature — single-cycle read-modify-write):
///   base + 0x1000  = XOR alias
///   base + 0x2000  = SET alias  (write 1 to set bits)
///   base + 0x3000  = CLR alias  (write 1 to clear bits)
static class RP2350
{
    // ---- RESETS (0x40020000) ----------------------------------------
    // Peripherals start in reset. Write the peripheral's bit to the CLR
    // alias to deassert reset and bring it out of reset.

    public const uint32 RESETS_BASE       = 0x40020000;
    public const uint32 RESETS_RESET_DONE = RESETS_BASE + 0x08;   // RO: bit=1 when out of reset
    public const uint32 RESETS_RESET_CLR  = RESETS_BASE + 0x3000; // atomic CLR alias

    public const uint32 RESET_IO_BANK0    = 1u << 6;  // bit 6
    public const uint32 RESET_PADS_BANK0  = 1u << 9;  // bit 9

    // ---- IO_BANK0 (0x40028000) --------------------------------------
    // GPIO_CTRL for pin N: IO_BANK0_BASE + N*8 + 4
    // Write FUNCSEL bits [4:0] = 5 to route the pin to SIO.

    public const uint32 IO_BANK0_BASE  = 0x40028000;
    public const uint32 FUNCSEL_SIO    = 5;

    // ---- PADS_BANK0 (0x40038000) ------------------------------------
    // Pad config for pin N: PADS_BANK0_BASE + 4 + N*4
    // RP2350 adds an ISO (isolation) bit that is SET after reset — must
    // be cleared before the pad drives or receives anything.

    public const uint32 PADS_BANK0_BASE = 0x40038000;
    public const uint32 PAD_ISO         = 1u << 8;  // isolation — clear to enable
    public const uint32 PAD_OD          = 1u << 7;  // output disable — keep 0 for output
    public const uint32 PAD_IE          = 1u << 6;  // input enable

    // ---- SIO (0xD0000000) ------------------------------------------
    // Single-cycle IO block. GPIO_OUT_SET/CLR are write-only; reading
    // GPIO_OUT gives the current driven value.

    // RP2350 interleaves GPIO_HI_* registers (for GPIO 32+) after every GPIO_*
    // register, shifting OUT_SET/CLR/XOR and all OE offsets vs RP2040.
    public const uint32 SIO_BASE          = 0xD0000000;
    public const uint32 SIO_GPIO_OUT      = SIO_BASE + 0x010;
    public const uint32 SIO_GPIO_OUT_SET  = SIO_BASE + 0x018;
    public const uint32 SIO_GPIO_OUT_CLR  = SIO_BASE + 0x020;
    public const uint32 SIO_GPIO_OUT_XOR  = SIO_BASE + 0x028;
    public const uint32 SIO_GPIO_OE       = SIO_BASE + 0x030;
    public const uint32 SIO_GPIO_OE_SET   = SIO_BASE + 0x038;
    public const uint32 SIO_GPIO_OE_CLR   = SIO_BASE + 0x040;

    // ---- Register access helpers -----------------------------------

    [Inline]
    public static uint32 Read(uint32 addr)
    {
        return *((uint32*)(void*)(uint)addr);
    }

    [Inline]
    public static void Write(uint32 addr, uint32 val)
    {
        *((uint32*)(void*)(uint)addr) = val;
    }
}
