namespace PicoSDK;

interface IChip
{
    // Per-pin address calculations — formula differs between chip families
    uint32 PadAddr(uint32 pin);
    uint32 CtrlAddr(uint32 pin);

    // Reset controller
    uint32 ResetsResetClrAddr { get; }
    uint32 ResetsDoneAddr     { get; }
    uint32 ResetIoBank0Bit    { get; }
    uint32 ResetPadsBank0Bit  { get; }

    // Pad control bits
    uint32 PadIsoBit { get; }
    uint32 PadOdBit  { get; }
    uint32 PadIeBit  { get; }

    // GPIO function select value for SIO routing
    uint32 GpioFuncSio { get; }

    // SIO GPIO registers
    uint32 GpioOutSetAddr { get; }
    uint32 GpioOutClrAddr { get; }
    uint32 GpioOeSetAddr  { get; }
}
