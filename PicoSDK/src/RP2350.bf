namespace PicoSDK;

/// RP2350 chip implementation. Provides register addresses and bit masks
/// for all peripherals. Pass an instance to Gpio.Use() to select this chip.
///
/// Atomic aliases (RP2350 feature — single-cycle read-modify-write):
///   base + 0x1000  = XOR alias
///   base + 0x2000  = SET alias  (write 1 to set bits)
///   base + 0x3000  = CLR alias  (write 1 to clear bits)
struct RP2350 : IChip
{
    // ---- PADS_BANK0 (0x40038000) ----------------------------------------
    // Pad config for pin N: base + 4 + N*4
    // RP2350 adds an ISO (isolation) bit set after reset — must be cleared.

    public uint32 PadAddr(uint32 pin) => 0x40038000u + 4 + pin * 4;

    // ---- IO_BANK0 (0x40028000) ------------------------------------------
    // GPIO_CTRL for pin N: base + N*8 + 4

    public uint32 CtrlAddr(uint32 pin) => 0x40028000u + pin * 8 + 4;

    // ---- RESETS (0x40020000) --------------------------------------------

    public uint32 ResetsResetClrAddr => 0x40020000u + 0x3000; // atomic CLR alias
    public uint32 ResetsDoneAddr     => 0x40020000u + 0x08;
    public uint32 ResetIoBank0Bit    => 1u << 6;
    public uint32 ResetPadsBank0Bit  => 1u << 9;

    // ---- Pad control bits -----------------------------------------------

    public uint32 PadIsoBit => 1u << 8; // isolation — clear to enable (RP2350-specific)
    public uint32 PadOdBit  => 1u << 7; // output disable — keep 0 for output
    public uint32 PadIeBit  => 1u << 6; // input enable

    // ---- SIO (0xD0000000) -----------------------------------------------
    // RP2350 interleaves GPIO_HI_* registers (for pins 32+) after every
    // GPIO_* register, shifting OUT_SET/CLR/XOR and OE offsets vs RP2040.

    public uint32 GpioFuncSio    => 5;
    public uint32 GpioOutSetAddr => 0xD0000000u + 0x018;
    public uint32 GpioOutClrAddr => 0xD0000000u + 0x020;
    public uint32 GpioOeSetAddr  => 0xD0000000u + 0x038;
}
