#!/usr/bin/env bash
# debug.sh — Flash and attach GDB to RP2350 via debugprobe (CMSIS-DAP / SWD)
#
# Requires: blink.elf already built (run build.sh first)
# Hardware:
#   Pico 2W (target)    ←SWD→   Pico 2W (debugprobe firmware)
#   Target GP2 → Probe GP2 (SWDIO)
#   Target GP3 → Probe GP3 (SWDCLK)
#   Target GND → Probe GND
#
# Usage:
#   bash helloworld/debug.sh            # flash + start GDB session
#   bash helloworld/debug.sh openocd    # run OpenOCD in foreground (see raw output)

set -euo pipefail

WORKSPACE_DIR="$(cd "$(dirname "$0")/.." && pwd)"
OUT_DIR="$WORKSPACE_DIR/helloworld/out"
ELF="$OUT_DIR/blink.elf"

OPENOCD_DIR="/c/Users/Herman/.pico-sdk/openocd/0.12.0+dev"
OPENOCD="$OPENOCD_DIR/openocd.exe"
OPENOCD_SCRIPTS="$OPENOCD_DIR/scripts"

TOOLCHAIN="/c/Users/Herman/.pico-sdk/toolchain/14_2_Rel1/bin"
GDB="$TOOLCHAIN/arm-none-eabi-gdb"

# Keep the terminal window open on exit so errors are visible
pause_on_exit() {
    local rc=$?
    echo ""
    if [ $rc -ne 0 ]; then
        echo "==> FAILED (exit code $rc)"
    fi
    echo "Press Enter to close..."
    read -r || true
}
trap pause_on_exit EXIT

if [ ! -f "$ELF" ]; then
    echo "ERROR: $ELF not found — run build.sh first"
    exit 1
fi

# OpenOCD args: CMSIS-DAP (debugprobe) + RP2350 target
OPENOCD_ARGS=(
    -s "$OPENOCD_SCRIPTS"
    -f interface/cmsis-dap.cfg
    -f target/rp2350.cfg
    -c "adapter speed 5000"
)

# ---- openocd-only mode: run in foreground so output is visible -------------
if [ "${1:-}" = "openocd" ]; then
    echo "==> Starting OpenOCD in foreground (Ctrl-C to quit)..."
    echo "    Command: $OPENOCD ${OPENOCD_ARGS[*]}"
    echo ""
    "$OPENOCD" "${OPENOCD_ARGS[@]}"
    exit $?
fi

# ---- full debug mode: OpenOCD in background, then GDB ----------------------
OPENOCD_LOG="$OUT_DIR/openocd.log"
echo "==> Starting OpenOCD (output → $OPENOCD_LOG)..."
echo "    Command: $OPENOCD ${OPENOCD_ARGS[*]}"

"$OPENOCD" "${OPENOCD_ARGS[@]}" > "$OPENOCD_LOG" 2>&1 &
OPENOCD_PID=$!

# Wait up to 3 seconds for OpenOCD to either become ready or die
for i in 1 2 3; do
    sleep 1
    if ! kill -0 "$OPENOCD_PID" 2>/dev/null; then
        echo ""
        echo "ERROR: OpenOCD exited immediately. Full log:"
        echo "------------------------------------------------------------"
        cat "$OPENOCD_LOG"
        echo "------------------------------------------------------------"
        exit 1
    fi
    # Check for the "Listening on port 3333" line that means it's ready
    if grep -q "Listening on port 3333" "$OPENOCD_LOG" 2>/dev/null; then
        break
    fi
done

if ! grep -q "Listening on port 3333" "$OPENOCD_LOG" 2>/dev/null; then
    echo "WARNING: OpenOCD may not be ready yet. Current log:"
    cat "$OPENOCD_LOG"
    echo ""
    echo "Attempting GDB connection anyway..."
fi

kill_openocd() { kill "$OPENOCD_PID" 2>/dev/null || true; }
trap kill_openocd EXIT

echo "==> OpenOCD running (PID $OPENOCD_PID)"
echo "==> Starting GDB — will flash and break at main..."
echo ""

"$GDB" "$ELF" \
    -ex "set pagination off" \
    -ex "target extended-remote :3333" \
    -ex "monitor reset halt" \
    -ex "load" \
    -ex "monitor reset halt" \
    -ex "thread 1" \
    -ex "break main"
