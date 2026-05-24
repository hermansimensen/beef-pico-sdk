namespace PicoSDK;

/// CYW43439 driver for Pico 2W.
///
/// Bring-up sequence:
///   1. Gpio.Use(RP2350())          — select chip (done in main before this)
///   2. Cyw43.Init()                — power on, gSPI init, verify comms
///   3. (firmware loading — TODO)
///   4. Cyw43.SetLed(true/false)    — toggle onboard LED
static class Cyw43
{
    /// Power on the CYW43439 and initialise the gSPI bus.
    /// Returns true if the chip responds correctly to gSPI transactions.
    public static bool Init()
    {
        // Step 1 — set up GPIO pins for gSPI in their idle states.
        Cyw43Bus.Init();

        // Step 2 — power on: drive WL_ON high and wait for the chip to boot.
        //   The CYW43439 needs ~150 ms after WL_ON before it accepts gSPI.
        Gpio.Set(Cyw43Regs.PIN_WL_ON);
        Delay(20000000); // ~133 ms at 150 MHz default clock

        // Step 3 — configure gSPI bus mode.
        //   The chip resets to 16-bit mode; we write the bus control register
        //   to switch to 32-bit mode and raise the interrupt polarity.
        //   This first write goes out using the reset-state gSPI framing and
        //   the chip accepts it regardless.
        uint32 busCtrl = Cyw43Regs.BUS_CTRL_WORD_32 |
                         Cyw43Regs.BUS_CTRL_IRQ_HIGH |
                         Cyw43Regs.BUS_CTRL_WAKEUP;
        Cyw43Bus.Write32(Cyw43Regs.FN_BUS, Cyw43Regs.REG_BUS_CTRL, busCtrl);

        // Step 4 — verify gSPI comms by reading the read-only test register.
        //   It always returns 0xFEEDBEAD regardless of chip state.
        uint32 testVal = Cyw43Bus.Read32(Cyw43Regs.FN_BUS, Cyw43Regs.REG_BUS_TEST_RO);
        if (testVal != Cyw43Regs.TEST_RO_VALUE)
            return false;

        // Step 5 — bring up the backplane by requesting the ALP clock.
        //   The backplane is not usable until this clock is stable.
        Cyw43Bus.Write32(Cyw43Regs.FN_BACKPLANE, Cyw43Regs.REG_CHIP_CLK_CSR, Cyw43Regs.ALP_AVAIL_REQ);

        uint32 clk;
        repeat
        {
            clk = Cyw43Bus.Read32(Cyw43Regs.FN_BACKPLANE, Cyw43Regs.REG_CHIP_CLK_CSR);
        }
        while ((clk & Cyw43Regs.ALP_AVAIL) == 0);

        // Step 6 — TODO: upload CYW43439 firmware binary into WLAN RAM.
        //   The ARM core inside the chip needs firmware before it can respond
        //   to GPIO commands. Firmware loading requires:
        //     a) Reset the WLAN ARM core via backplane registers.
        //     b) DMA the ~230 KB firmware blob into WLAN RAM via FN_WLAN.
        //     c) Release the ARM core reset and wait for it to signal ready.

        // Step 7 — TODO: start the WLAN core and wait for the firmware
        //   to write its "ready" marker into a known backplane address.

        // Step 8 — TODO: configure WL_GPIO0 as output for LED control.

        return true;
    }

    /// Turn the Pico 2W onboard LED on or off.
    /// Requires firmware to be loaded (Steps 6–8 above).
    public static void SetLed(bool on)
    {
        // TODO: after firmware is running, WL_GPIO0 is controlled by writing
        //   to the chip's GPIO registers through the backplane.
        //   Exact register path: cyw43_gpio_set(WL_GPIO_LED_PIN, on)
    }

    static void Delay(int32 count)
    {
        var c = count;
        while (c-- > 0) {}
    }
}
