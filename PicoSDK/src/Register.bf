namespace PicoSDK;

using System;

static class Register
{
    [Inline]
    public static uint32 Read(uint32 addr) =>
        *((uint32*)(void*)(uint)addr);

    [Inline]
    public static void Write(uint32 addr, uint32 val)
    {
        *((uint32*)(void*)(uint)addr) = val;
    }
}
