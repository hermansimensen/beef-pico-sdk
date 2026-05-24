#!/usr/bin/env bash
# openocd_server.sh — Flash binary, halt target, and start OpenOCD server
#
# Programs blink.elf onto the RP2350, leaves the target halted, then runs
# OpenOCD in the foreground so the Beef IDE (or any other GDB-remote client)
# can connect to port 3333.  Press Ctrl-C to stop.
#
# Hardware: Pico 2W target ←SWD→ Pico 2W debugprobe (CMSIS-DAP)

set -euo pipefail

OPENOCD_DIR="/c/Users/Herman/.pico-sdk/openocd/0.12.0+dev"
OPENOCD="$OPENOCD_DIR/openocd.exe"
OPENOCD_SCRIPTS="$OPENOCD_DIR/scripts"

# Use a Windows-style path (forward slashes) so OpenOCD.exe can find the file.
# Git Bash paths like /c/Users/... are not understood by native Windows binaries
# inside -c "..." command strings.
ELF="C:/Users/Herman/Projects/pico_beef_blink/helloworld/out/blink.elf"

pause_on_exit() {
    local rc=$?
    echo ""
    if [ $rc -ne 0 ]; then
        echo "==> OpenOCD exited with code $rc"
    fi
    echo "Press Enter to close..."
    read -r || true
}
trap pause_on_exit EXIT

# Git Bash can resolve C:/... paths for the -f test even though they look like
# Windows paths.
if [ ! -f "$ELF" ]; then
    echo "ERROR: ELF not found: $ELF"
    echo "       Build the project first, then re-run this script."
    exit 1
fi

echo "==> Flashing $ELF and starting OpenOCD server on port 3333..."
echo "    (Press Ctrl-C to stop)"
echo ""

"$OPENOCD" \
    -s "$OPENOCD_SCRIPTS" \
    -f interface/cmsis-dap.cfg \
    -f target/rp2350.cfg \
    -c "adapter speed 5000" \
    -c "program {$ELF} verify" \
    -c "reset halt"
