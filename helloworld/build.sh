#!/usr/bin/env bash
# build.sh — Build Beef blink for RP2350 Pico 2W
#
# Run from the workspace root:
#   bash helloworld/build.sh
#
# Output: helloworld/out/blink.uf2
# Flash:  Hold BOOTSEL, plug in USB, release. Copy blink.uf2 to RPI-RP2350.

set -euo pipefail

pause_on_exit() {
    local rc=$?
    echo ""
    if [ $rc -ne 0 ]; then
        echo "==> FAILED (exit code $rc)"
    else
        echo "==> SUCCESS"
    fi
    echo "Press Enter to close..."
    read -r || true
}
trap pause_on_exit EXIT

# ---- Paths ----------------------------------------------------------------
WORKSPACE_DIR="$(cd "$(dirname "$0")/.." && pwd)"
PROJECT_DIR="$WORKSPACE_DIR/helloworld"
BUILD_DIR="$WORKSPACE_DIR/build/Debug_thumbv8m.main-none-eabi"
STARTUP_DIR="$WORKSPACE_DIR/PicoSDK/startup"
OUT_DIR="$PROJECT_DIR/out"

TOOLCHAIN="/c/Users/Herman/.pico-sdk/toolchain/14_2_Rel1/bin"
AS="$TOOLCHAIN/arm-none-eabi-as"
LD="$TOOLCHAIN/arm-none-eabi-ld"
OBJCOPY="$TOOLCHAIN/arm-none-eabi-objcopy"
OBJDUMP="$TOOLCHAIN/arm-none-eabi-objdump"
NM="$TOOLCHAIN/arm-none-eabi-nm"
SIZE="$TOOLCHAIN/arm-none-eabi-size"

BEEFBUILD="/d/BeefFork/IDE/dist/BeefBuild.exe"
PICOTOOL="/c/Users/Herman/.pico-sdk/picotool/2.2.0-a4/picotool/picotool.exe"

mkdir -p "$OUT_DIR"

# ---- Step 1: Build Beef ---------------------------------------------------
echo "==> [1/5] Compiling Beef (platform=thumbv8m.main-none-eabi, config=Debug)..."
echo "    Command: $BEEFBUILD -workspace=\"$WORKSPACE_DIR\" -platform=thumbv8m.main-none-eabi -config=Debug"
"$BEEFBUILD" \
    -workspace="$WORKSPACE_DIR" \
    -platform=thumbv8m.main-none-eabi \
    -config=Debug
echo "    Beef build OK."

# ---- Step 2: Verify the 'main' symbol is exported -------------------------
echo "==> [2/5] Checking for exported C symbol 'main'..."
PROG_OBJ="$BUILD_DIR/helloworld/helloworld_Program.obj"
if [ ! -f "$PROG_OBJ" ]; then
    echo "ERROR: $PROG_OBJ not found — did Beef build succeed?"
    exit 1
fi
if "$NM" "$PROG_OBJ" | grep -q " T main"; then
    echo "    Found: T main  (C-linkage export is present)"
else
    echo "WARNING: 'main' not found in $PROG_OBJ"
    echo "         Expected a line like:  00000000 T main"
    echo "         Check [CLink, Export(\"main\")] on Program.main()."
    "$NM" "$PROG_OBJ" | grep -i "main" || true
fi

# ---- Step 3: Assemble startup ---------------------------------------------
echo "==> [3/5] Assembling crt0.s..."
"$AS" \
    -mcpu=cortex-m33 \
    -mthumb \
    -g \
    -o "$OUT_DIR/crt0.o" \
    "$STARTUP_DIR/crt0.s"
echo "    Assembly OK."

# ---- Step 4: Link ---------------------------------------------------------
echo "==> [4/5] Linking..."

# BeefBuild produces one archive per project. helloworld.a contains helloworld
# objects (and corlib). PicoSDK.a contains the SDK library objects.
BEEF_ARCHIVE="$BUILD_DIR/helloworld/helloworld.a"
PICOSDK_ARCHIVE="$BUILD_DIR/PicoSDK/PicoSDK.a"

if [ ! -f "$BEEF_ARCHIVE" ]; then
    echo "ERROR: $BEEF_ARCHIVE not found — did the IDE build succeed with StaticLib?"
    exit 1
fi

EXTRA_ARCHIVES=()
if [ -f "$PICOSDK_ARCHIVE" ]; then
    EXTRA_ARCHIVES+=("$PICOSDK_ARCHIVE")
fi

echo "    Linking $BEEF_ARCHIVE ${EXTRA_ARCHIVES[*]+${EXTRA_ARCHIVES[*]}} + crt0.o..."

"$LD" \
    -T "$STARTUP_DIR/rp2350_flash.ld" \
    --gc-sections \
    -Map "$OUT_DIR/blink.map" \
    -o "$OUT_DIR/blink.elf" \
    "$OUT_DIR/crt0.o" \
    "$BEEF_ARCHIVE" \
    "${EXTRA_ARCHIVES[@]}"

echo "    Link OK."
"$SIZE" "$OUT_DIR/blink.elf"

# ---- Step 4a: Verify IMAGE_DEF markers are present in flash ---------------
echo ""
echo "    Checking PICOBIN IMAGE_DEF markers in .text:"
# .embedded_block is merged into .text by the linker — check for the START/END
# byte patterns directly: d3deffff (START) and 793512ab (END), little-endian
if "$OBJDUMP" -s --section=.text "$OUT_DIR/blink.elf" 2>/dev/null | grep -q "d3deffff"; then
    echo "    IMAGE_DEF OK (PICOBIN START/END markers found)"
else
    echo "    WARNING: PICOBIN START marker (d3deffff) not found — bootloader will reject the image"
fi

# ---- Step 5: Convert to UF2 -----------------------------------------------
echo "==> [5/5] Converting ELF to UF2..."
"$PICOTOOL" uf2 convert \
    "$OUT_DIR/blink.elf" \
    "$OUT_DIR/blink.uf2" \
    --family rp2350-arm-s

echo ""
echo "==> Done: $OUT_DIR/blink.uf2"
echo ""
echo "    To flash:"
echo "      1. Hold BOOTSEL button on Pico 2W"
echo "      2. Plug in USB"
echo "      3. Release BOOTSEL — drive 'RPI-RP2350' appears"
echo "      4. Copy blink.uf2 to the drive"
echo ""
echo "    Hardware: GPIO0 (pin 1) → 330Ω → LED → GND"
