#!/bin/sh
# Name: Claude Hue Draw
# Author: Claude
# Calibration: stops the Kindle UI, rotates the framebuffer to landscape, measures
# it, draws a sample dashboard, holds 25s, then restores everything. If anything
# goes wrong the screen comes back on its own after ~25s; a Kindle restart also
# fully recovers. Hold the Kindle in LANDSCAPE and photograph the screen.
# Detach from the library process first, so stopping the framework can't kill us
# mid-way and leave the UI down.
if [ "$1" != "__go" ]; then
  setsid sh "$0" __go < /dev/null > /mnt/us/claude-hue-draw.log 2>&1 &
  exit 0
fi

FB=/mnt/us/libkh/bin/fbink
REP=/mnt/us/claude-hue-draw.txt
ROTS="/sys/class/graphics/fb0/rotate /sys/devices/platform/mxc_epdc_fb/graphics/fb0/rotate"
: > "$REP"
log(){ echo "$*" >> "$REP"; }

# find a writable rotate control and remember the original value
ROT=""; ORIG=""
for p in $ROTS; do [ -w "$p" ] && { ROT=$p; ORIG=$(cat "$p" 2>/dev/null); break; }; done
log "rotate node: ${ROT:-none}  original: ${ORIG:-?}"

restore(){
  [ -n "$ROT" ] && [ -n "$ORIG" ] && echo "$ORIG" > "$ROT" 2>/dev/null
  start pillow 2>/dev/null; start framework 2>/dev/null; start lab126_gui 2>/dev/null
}
trap restore INT TERM EXIT

stop lab126_gui 2>/dev/null; stop framework 2>/dev/null; stop pillow 2>/dev/null
sleep 2

# try landscape rotation = 1 (CW). (We'll compare with 3 next time if needed.)
[ -n "$ROT" ] && echo 1 > "$ROT" 2>/dev/null
sleep 1

log "--- geometry after rotate (fbink -E) ---"
"$FB" -E -q -y 0 "probe" >> "$REP" 2>&1

# draw a sample dashboard
"$FB" -c -q 2>/dev/null
"$FB" -q -S 4 -y 0 -x 1 "CLAUDE HUE" 2>/dev/null
"$FB" -q -S 4 -y 0 -x -12 "LIVING ROOM" 2>/dev/null
"$FB" -q -S 2 -y 3 -x 1 "Living Room Stripe      ON    100%" 2>/dev/null
"$FB" -q -S 2 -y 5 -x 1 "Sofa Floor Lamp         ON     45%" 2>/dev/null
"$FB" -q -S 2 -y 7 -x 1 "Window Lamp             ON     60%" 2>/dev/null
"$FB" -q -S 2 -y 9 -x 1 "Dining Table Lamp       off     --" 2>/dev/null
"$FB" -q -S 2 -y 11 -x 1 "Black Spot (3 bulbs)    off     --" 2>/dev/null
"$FB" -q -S 2 -P 45 -y 14 2>/dev/null
# corner markers to reveal orientation + extent
"$FB" -q -S 1 -y 0  -x 0  "TL" 2>/dev/null
"$FB" -q -S 1 -y -1 -x -3 "BR" 2>/dev/null

log "drew sample at $(date)"
sleep 25
echo "Done. Plug in and send Claude the photo + claude-hue-draw.txt."
