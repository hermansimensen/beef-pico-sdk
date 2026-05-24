namespace PicoSDK;

using System;

/// gSPI bit-bang transport for the CYW43439.
///
/// gSPI is Broadcom's half-duplex SPI variant: MOSI and MISO share one
/// wire (PIN_WL_D). The host drives the line during writes and tristates
/// it during reads, toggling the RP2350 output-enable bit to switch.
///
/// Protocol: CPOL=0, CPHA=0 — clock idles low, data sampled on rising edge.
/// Every transaction is: [4-byte command] [N bytes data].
/// For reads, the CYW43439 inserts a fixed response-delay before data.
static class Cyw43Bus
{
    // After a read command the CYW43439 needs one dummy word (4 bytes) of
    // clock cycles before it starts driving valid data onto the line.
    const int RESPONSE_DELAY_WORDS = 1;

    /// Set up all four gSPI GPIO pins in their idle states.
    /// Must be called before any other Cyw43Bus method.
    public static void Init()
    {
        // WL_ON: output, low — Cyw43.Init() drives this high to power the chip
        Gpio.Init(Cyw43Regs.PIN_WL_ON);
        Gpio.Clear(Cyw43Regs.PIN_WL_ON);

        // WL_CS: output, high — deasserted (active low)
        Gpio.Init(Cyw43Regs.PIN_WL_CS);
        Gpio.Set(Cyw43Regs.PIN_WL_CS);

        // WL_CLK: output, low — idle state for CPOL=0
        Gpio.Init(Cyw43Regs.PIN_WL_CLK);
        Gpio.Clear(Cyw43Regs.PIN_WL_CLK);

        // WL_D: output, low — direction will be toggled per-transaction
        Gpio.Init(Cyw43Regs.PIN_WL_D);
        Gpio.Clear(Cyw43Regs.PIN_WL_D);
    }

    /// Write a 32-bit value to a register in the given function space.
    public static void Write32(uint32 fn, uint32 addr, uint32 val)
    {
        CsLow();
        SendWord(MakeCmd(true, fn, addr, 4));
        SendWord(val);
        CsHigh();
    }

    /// Read a 32-bit value from a register in the given function space.
    public static uint32 Read32(uint32 fn, uint32 addr)
    {
        CsLow();
        SendWord(MakeCmd(false, fn, addr, 4));

        // Switch data line to input before the chip starts driving it.
        DataToInput();

        // Consume the response-delay dummy word(s).
        for (int i = 0; i < RESPONSE_DELAY_WORDS; i++)
            RecvWord();

        uint32 val = RecvWord();
        CsHigh();

        // Restore data line to output for next write.
        DataToOutput();

        return val;
    }

    // ---- Command word construction --------------------------------------

    static uint32 MakeCmd(bool write, uint32 fn, uint32 addr, uint32 size) =>
        (write ? Cyw43Regs.CMD_WRITE : 0u) |
        Cyw43Regs.CMD_INCR |
        (fn << 28) |
        ((addr & 0x1FFFFu) << 11) |
        (size & 0x7FFu);

    // ---- Chip-select and data-direction control -------------------------

    static void CsLow()       => Register.Write(Cyw43Regs.SIO_GPIO_OUT_CLR, 1u << (int)Cyw43Regs.PIN_WL_CS);
    static void CsHigh()      => Register.Write(Cyw43Regs.SIO_GPIO_OUT_SET, 1u << (int)Cyw43Regs.PIN_WL_CS);
    static void DataToOutput() => Register.Write(Cyw43Regs.SIO_GPIO_OE_SET, 1u << (int)Cyw43Regs.PIN_WL_D);
    static void DataToInput()  => Register.Write(Cyw43Regs.SIO_GPIO_OE_CLR, 1u << (int)Cyw43Regs.PIN_WL_D);

    // ---- Bit-bang SPI --------------------------------------------------

    static void SendBit(bool bit)
    {
        if (bit)
            Register.Write(Cyw43Regs.SIO_GPIO_OUT_SET, 1u << (int)Cyw43Regs.PIN_WL_D);
        else
            Register.Write(Cyw43Regs.SIO_GPIO_OUT_CLR, 1u << (int)Cyw43Regs.PIN_WL_D);

        // Rising edge — CYW43439 samples data here
        Register.Write(Cyw43Regs.SIO_GPIO_OUT_SET, 1u << (int)Cyw43Regs.PIN_WL_CLK);
        // Falling edge — CYW43439 advances to next bit
        Register.Write(Cyw43Regs.SIO_GPIO_OUT_CLR, 1u << (int)Cyw43Regs.PIN_WL_CLK);
    }

    static bool RecvBit()
    {
        // Rising edge — we sample here
        Register.Write(Cyw43Regs.SIO_GPIO_OUT_SET, 1u << (int)Cyw43Regs.PIN_WL_CLK);
        bool bit = (Register.Read(Cyw43Regs.SIO_GPIO_IN) & (1u << (int)Cyw43Regs.PIN_WL_D)) != 0;
        // Falling edge — CYW43439 drives next bit after this
        Register.Write(Cyw43Regs.SIO_GPIO_OUT_CLR, 1u << (int)Cyw43Regs.PIN_WL_CLK);
        return bit;
    }

    // Sends MSB first.
    static void SendWord(uint32 word)
    {
        for (int i = 31; i >= 0; i--)
            SendBit((word >> i) & 1u != 0);
    }

    // Receives MSB first.
    static uint32 RecvWord()
    {
        uint32 val = 0;
        for (int i = 31; i >= 0; i--)
            if (RecvBit())
                val |= 1u << i;
        return val;
    }
}
