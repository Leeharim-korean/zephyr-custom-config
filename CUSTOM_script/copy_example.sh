#!/bin/bash
# copy_example.sh — Copy example project to zephyr/samples/basic/
#
# Usage: ./copy_example.sh <example_name>
# Example: ./copy_example.sh cpu_bench
#          ./copy_example.sh mem_probe

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
EXAMPLES_DIR="$SCRIPT_DIR/examples"
ZEPHYR_SAMPLES="$SCRIPT_DIR/../zephyrproject/zephyr/samples/basic"
BOARD="mps2/an521/cpu0"

EXAMPLE="$1"
if [ -z "$EXAMPLE" ]; then
    echo "Usage: $0 <example_name>"
    echo ""
    echo "Available examples:"
    ls -d "$EXAMPLES_DIR"/*/ 2>/dev/null | xargs -I{} basename {}
    exit 1
fi

SRC="$EXAMPLES_DIR/$EXAMPLE"
DEST="$ZEPHYR_SAMPLES/$EXAMPLE"

if [ ! -d "$SRC" ]; then
    echo "[ERROR] Example not found: $SRC"
    echo ""
    echo "Available examples:"
    ls -d "$EXAMPLES_DIR"/*/ 2>/dev/null | xargs -I{} basename {}
    exit 1
fi

if [ -d "$DEST" ]; then
    echo "[SKIP] Already exists: $DEST"
else
    cp -r "$SRC" "$DEST"
    echo "[COPY] $SRC → $DEST"
fi

echo ""
echo "===== Build command ====="
echo ""
echo "  west build -b $BOARD zephyr/samples/basic/$EXAMPLE --pristine"
echo ""
