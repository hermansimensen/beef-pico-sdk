namespace helloworld;

using System;

class Program
{
    const uint32 LED_PIN = 0; // GPIO0 — pin 1 on the header. Wire: GPIO0 → 330Ω → LED → GND

    /// Entry point called from crt0.s via C symbol "main".
    /// [CLink] = C linkage — symbol emitted as "main" (no Beef name mangling).
    [Export, CLink]
    public static void main()
    {
        GpioInit(LED_PIN);

        while (true)
        {
            GpioSet(LED_PIN);
            Delay(1500000);   // ~on time

            GpioClear(LED_PIN);
            Delay(1500000);   // ~off time
        }
    }

    static void GpioInit(uint32 pin)
    {
        // 1. Deassert reset for IO_BANK0 and PADS_BANK0 (both start in reset
        //    after power-on). Write to the CLR atomic alias — sets those bits
        //    in RESETS.RESET to 0, which releases the peripheral from reset.
        RP2350.Write(RP2350.RESETS_RESET_CLR,
            RP2350.RESET_IO_BANK0 | RP2350.RESET_PADS_BANK0);

        // 2. Wait until reset is complete for both peripherals.
        let mask = RP2350.RESET_IO_BANK0 | RP2350.RESET_PADS_BANK0;
        while ((RP2350.Read(RP2350.RESETS_RESET_DONE) & mask) != mask) {}

        // 3. Clear the RP2350 pad isolation bit (ISO, bit 8).
        //    After reset, ISO=1 forces the pad output low and disables input.
        //    Also ensure OD=0 (output not disabled).
        let padAddr = RP2350.PADS_BANK0_BASE + 4 + pin * 4;
        var padVal = RP2350.Read(padAddr);
        padVal &= ~RP2350.PAD_ISO;    // un-isolate
        padVal &= ~RP2350.PAD_OD;     // enable output driver
        padVal |= RP2350.PAD_IE;      // keep input buffer active (harmless)
        RP2350.Write(padAddr, padVal);

        // 4. Set GPIO function to SIO (FUNCSEL = 5).
        //    IO_BANK0 GPIO_CTRL for pin N lives at IO_BANK0_BASE + N*8 + 4.
        let ctrlAddr = RP2350.IO_BANK0_BASE + pin * 8 + 4;
        RP2350.Write(ctrlAddr, RP2350.FUNCSEL_SIO);

        // 5. Drive output low before enabling OE to avoid a glitch.
        RP2350.Write(RP2350.SIO_GPIO_OUT_CLR, 1u << (int)pin);

        // 6. Enable output direction.
        RP2350.Write(RP2350.SIO_GPIO_OE_SET, 1u << (int)pin);
    }

    [Inline]
    static void GpioSet(uint32 pin)
    {
        RP2350.Write(RP2350.SIO_GPIO_OUT_SET, 1u << (int)pin);
    }

    [Inline]
    static void GpioClear(uint32 pin)
    {
        RP2350.Write(RP2350.SIO_GPIO_OUT_CLR, 1u << (int)pin);
    }

    static void Delay(int32 count)
    {
        // Simple busy-wait. Each iteration is a few cycles on Cortex-M33
        // running at the RP2350 default ~150 MHz. Adjust count as needed.
        var c = count;
        while (c-- > 0) {}
    }
}
