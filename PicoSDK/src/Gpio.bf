namespace PicoSDK;

using System;

static class Gpio
{
    static IChip sChip;

    /// Call once at startup to select the target chip before any GPIO operations.
    public static void Use(IChip chip) { sChip = chip; }

    public static void Init(uint32 pin)
    {
        let resetMask = sChip.ResetIoBank0Bit | sChip.ResetPadsBank0Bit;
        Register.Write(sChip.ResetsResetClrAddr, resetMask);
        while ((Register.Read(sChip.ResetsDoneAddr) & resetMask) != resetMask) {}

        let padAddr = sChip.PadAddr(pin);
        var padVal  = Register.Read(padAddr);
        padVal &= ~sChip.PadIsoBit;
        padVal &= ~sChip.PadOdBit;
        padVal |=  sChip.PadIeBit;
        Register.Write(padAddr, padVal);

        Register.Write(sChip.CtrlAddr(pin), sChip.GpioFuncSio);

        Register.Write(sChip.GpioOutClrAddr, 1u << (int)pin);
        Register.Write(sChip.GpioOeSetAddr,  1u << (int)pin);
    }

    [Inline]
    public static void Set(uint32 pin)
    {
        Register.Write(sChip.GpioOutSetAddr, 1u << (int)pin);
    }

    [Inline]
    public static void Clear(uint32 pin)
    {
        Register.Write(sChip.GpioOutClrAddr, 1u << (int)pin);
    }
}
