namespace PicoSDK;

/// CYW43439 register addresses, bit masks, and Pico 2W pin assignments.
static class Cyw43Regs
{
    // ---- Pico 2W: RP2350 GPIO pins wired to CYW43439 --------------------
    public const uint32 PIN_WL_ON  = 23; // WL_REG_ON — power enable (active high)
    public const uint32 PIN_WL_D   = 24; // gSPI data  — half-duplex MOSI/MISO
    public const uint32 PIN_WL_CS  = 25; // gSPI chip select (active low)
    public const uint32 PIN_WL_CLK = 29; // gSPI clock

    // ---- gSPI function codes (bits [29:28] of every command word) -------
    // Each function maps to a different address space inside the chip.
    public const uint32 FN_BUS       = 0; // SPI bus control registers (0x000–0x1FF)
    public const uint32 FN_BACKPLANE = 1; // chip backplane/registers   (up to 0x1FFFF)
    public const uint32 FN_WLAN      = 2; // WLAN data / firmware DMA   (up to 0x1FFF)

    // ---- gSPI command word layout ---------------------------------------
    // [31]    R/W        — 1 = write, 0 = read
    // [30]    Increment  — 1 = auto-increment address after each word
    // [29:28] Function   — FN_BUS / FN_BACKPLANE / FN_WLAN
    // [27:11] Address    — 17-bit address within the selected function
    // [10:0]  Byte count — number of bytes to transfer
    public const uint32 CMD_WRITE = 0x80000000;
    public const uint32 CMD_INCR  = 0x40000000;

    // ---- SPI bus control register (FN_BUS, addr 0x0000) -----------------
    public const uint32 REG_BUS_CTRL      = 0x0000;
    public const uint32 BUS_CTRL_WORD_32  = 1u << 5;  // 32-bit word mode (default is 16-bit)
    public const uint32 BUS_CTRL_IRQ_HIGH = 1u << 4;  // interrupt active high
    public const uint32 BUS_CTRL_WAKEUP   = 1u << 15; // wake from deep sleep

    // ---- SPI test / status registers (FN_BUS) ---------------------------
    public const uint32 REG_BUS_STATUS    = 0x000E;
    public const uint32 REG_BUS_TEST_RO   = 0x0014; // always reads 0xFEEDBEAD
    public const uint32 REG_BUS_TEST_RW   = 0x0018; // scratchpad — write and read back
    public const uint32 TEST_RO_VALUE     = 0xFEEDBEAD;

    // ---- Backplane: chip clock control (FN_BACKPLANE) -------------------
    // Must enable ALP clock before the backplane is usable.
    public const uint32 REG_CHIP_CLK_CSR  = 0x1000E;
    public const uint32 ALP_AVAIL_REQ     = 1u << 3; // request ALP clock
    public const uint32 ALP_AVAIL         = 1u << 6; // ALP clock is ready

    // ---- CYW43439 identification ----------------------------------------
    // 43439 decimal = 0xA9AF
    public const uint32 CHIP_ID           = 0xA9AF;

    // ---- LED: onboard LED is WL_GPIO0 on the CYW43439 -------------------
    // Controlling it requires firmware to be loaded and the ARM core running.
    public const uint32 WL_GPIO_LED_PIN   = 0;

    // ---- RP2350 SIO registers used directly by gSPI bit-bang ------------
    // These are silicon-level addresses, identical on all RP2350 boards.
    public const uint32 SIO_GPIO_IN      = 0xD0000004;
    public const uint32 SIO_GPIO_OUT_SET = 0xD0000018;
    public const uint32 SIO_GPIO_OUT_CLR = 0xD0000020;
    public const uint32 SIO_GPIO_OE_SET  = 0xD0000038;
    public const uint32 SIO_GPIO_OE_CLR  = 0xD0000040;
}
