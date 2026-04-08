#!/bin/bash
# restore.sh — Restore original files from .txt backup
#
# Usage: ./restore.sh <category>
# Example: ./restore.sh clock_custom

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

# Count files to restore
EXPECTED=0
for custom_file in "$CUSTOM_DIR"/*; do
    filename="$(basename "$custom_file")"
    original_rel="$(echo "$filename" | sed 's/+/\//g')"
    original="$ZEPHYR_BASE/$original_rel"
    if [ -f "${original}.txt" ]; then
        EXPECTED=$((EXPECTED + 1))
    fi
done

echo "Target: ${EXPECTED} file(s) to restore"
echo ""

COUNT=0

for custom_file in "$CUSTOM_DIR"/*; do
    filename="$(basename "$custom_file")"

    # Restore original path from + separated prefix
    original_rel="$(echo "$filename" | sed 's/+/\//g')"
    original="$ZEPHYR_BASE/$original_rel"
    backup="${original}.txt"

    # Only proceed if backup exists
    if [ ! -f "$backup" ]; then
        echo "[SKIP] No backup (not applied): $backup"
        continue
    fi

    # Delete copied custom file
    rm "$original"
    echo "[DELETE] $original"

    # Remove .txt extension to restore original
    mv "$backup" "$original"
    echo "[RESTORE] ${backup} → $original"

    COUNT=$((COUNT + 1))
done

echo ""

# Delete backup folder only if all files restored successfully
if [ "$COUNT" -eq "$EXPECTED" ] && [ "$COUNT" -gt 0 ] && [ -d "$BACKUP_DIR" ]; then
    rm -rf "$BACKUP_DIR"
    echo "Done: ${COUNT}/${EXPECTED} file(s) restored — backup folder deleted"
else
    echo "Done: ${COUNT}/${EXPECTED} file(s) restored"
    if [ "$COUNT" -ne "$EXPECTED" ]; then
        echo "[WARN] Restore count mismatch — backup folder kept: $BACKUP_DIR"
        echo ""
        echo "Failed to restore:"
        for custom_file in "$CUSTOM_DIR"/*; do
            filename="$(basename "$custom_file")"
            original_rel="$(echo "$filename" | sed 's/+/\//g')"
            original="$ZEPHYR_BASE/$original_rel"
            if [ -f "${original}.txt" ]; then
                echo "  - $original_rel"
            fi
        done
    fi
fi
