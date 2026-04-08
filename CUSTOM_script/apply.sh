#!/bin/bash
# apply.sh — Apply custom config files to original locations
#
# Usage: ./apply.sh <category>
# Example: ./apply.sh clock_custom

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ZEPHYR_BASE="$SCRIPT_DIR/../zephyrproject/zephyr"

CATEGORY="$1"
if [ -z "$CATEGORY" ]; then
    echo "Usage: $0 <category>"
    echo "Example: $0 clock_custom"
    echo ""
    echo "Available categories:"
    ls -d "$SCRIPT_DIR"/*_custom 2>/dev/null | xargs -I{} basename {}
    exit 1
fi

CUSTOM_DIR="$SCRIPT_DIR/$CATEGORY"
if [ ! -d "$CUSTOM_DIR" ]; then
    echo "[ERROR] Directory not found: $CUSTOM_DIR"
    exit 1
fi

BACKUP_DIR="$SCRIPT_DIR/backup"
mkdir -p "$BACKUP_DIR"

COUNT=0

for custom_file in "$CUSTOM_DIR"/*; do
    filename="$(basename "$custom_file")"

    # Restore original path from + separated prefix
    # e.g. boards+arm+mps2+mps2_an521-common.dtsi → boards/arm/mps2/mps2_an521-common.dtsi
    original_rel="$(echo "$filename" | sed 's/+/\//g')"
    original="$ZEPHYR_BASE/$original_rel"

    if [ ! -f "$original" ]; then
        echo "[SKIP] Original not found: $original"
        continue
    fi

    # Check if already applied
    if [ -f "${original}.txt" ]; then
        echo "[SKIP] Already applied: $original (backup exists)"
        continue
    fi

    # Safe copy to backup folder
    cp "$original" "$BACKUP_DIR/$filename"
    echo "[SAFE]   $original → $BACKUP_DIR/$filename"

    # Rename original → .txt
    mv "$original" "${original}.txt"
    # echo "mv \"$original\" \"${original}.txt\""
    echo "[BACKUP] $original → ${original}.txt"

    # Copy custom file to original location
    cp "$custom_file" "$original"
    # echo "cp \"$custom_file\" \"$original\""
    echo "[APPLY]  $custom_file → $original"

    COUNT=$((COUNT + 1))
done

echo ""
echo "Done: ${COUNT} file(s) applied"
