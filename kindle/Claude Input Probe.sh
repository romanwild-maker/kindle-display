#!/bin/sh
# Name: Claude Input Probe
# Author: Claude
# Lists the Kindle's input devices, then records 25 seconds of input as hex
# so Claude can map the touchscreen and the page-turn buttons.
# WHILE IT RUNS: tap the 4 corners of the screen, then press each page-turn
# button twice. Then connect USB and send Claude the file it writes.
DIR=/var/tmp/claude
OUT=/mnt/us/claude-input.txt
SECS=25
mkdir -p "$DIR"
: > "$OUT"
log() { echo "$*"; echo "$*" >> "$OUT"; }

log "=== input devices ==="
for d in /sys/class/input/event*; do
  [ -e "$d" ] || continue
  e=$(basename "$d")
  n=$(cat "$d/device/name" 2>/dev/null)
  log "$e: $n"
done

log "=== capturing ${SECS}s: tap 4 corners, then each page button twice ==="
pids=""
for dev in /dev/input/event*; do
  [ -e "$dev" ] || continue
  e=$(basename "$dev")
  dd if="$dev" of="$DIR/raw_$e.bin" bs=16 2>/dev/null &
  pids="$pids $!"
done
sleep "$SECS"
for p in $pids; do kill "$p" 2>/dev/null; done

for f in $DIR/raw_event*.bin; do
  [ -s "$f" ] || continue
  e=$(basename "$f" .bin | sed 's/^raw_//')
  log "--- events from $e ---"
  od -An -tx1 -w16 "$f" >> "$OUT" 2>/dev/null
  rm -f "$f"
done
log "=== done ==="
echo "Done. Connect USB and send Claude /mnt/us/claude-input.txt"
