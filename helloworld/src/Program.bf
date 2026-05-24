namespace helloworld;

using System;
using PicoSDK;

class Program
{
    const uint32 LED_PIN = 0; // GPIO0 — pin 1 on the header. Wire: GPIO0 → 330Ω → LED → GND

    [Export, CLink]
    public static void main()
    {
        Gpio.Use(RP2350());

        Gpio.Init(LED_PIN);

        while (true)
        {
            Gpio.Set(LED_PIN);
            Delay(1500000);

            Gpio.Clear(LED_PIN);
            Delay(1500000);
        }
    }

    static void Delay(int32 count)
    {
        var c = count;
        while (c-- > 0) {}
    }
}
