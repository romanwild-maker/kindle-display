#!/bin/sh
# Name: Claude Hue Draw
# Author: Claude
# Safe calibration: PAUSES the Kindle UI (does not stop it), rotates to landscape,
# draws a sample dashboard, holds ~12s, then un-pauses and restores. Pausing avoids
# the watchdog reboot that stopping caused. A Kindle restart also fully recovers.
# Hold the Kindle in LANDSCAPE and photograph the screen.

if [ "$1" != "__go" ]; then
  setsid sh "$0" __go < /dev/null > /mnt/us/claude-hue-draw.log 2>&1 &
  exit 0
fi

FB=/mnt/us/libkh/bin/fbink
P=com.lab126.powerd
REP=/mnt/us/claude-hue-draw.txt
ROTS="/sys/class/graphics/fb0/rotate /sys/devices/platform/mxc_epdc_fb/graphics/fb0/rotate"
: > "$REP"; log(){ echo "$*" >> "$REP"; }

ROT=""; ORIG=""
for p in $ROTS; do [ -w "$p" ] && { ROT=$p; ORIG=$(cat "$p" 2>/dev/null); break; }; done
log "rotate node: ${ROT:-none}  original: ${ORIG:-?}"

restore(){
  killall -CONT cvm 2>/dev/null
  lipc-set-prop $P preventScreenSaver 0 2>/dev/null
  [ -n "$ROT" ] && [ -n "$ORIG" ] && echo "$ORIG" > "$ROT" 2>/dev/null
}
trap restore INT TERM EXIT

# Pause (freeze) the framework instead of stopping it -> no watchdog reboot.
lipc-set-prop $P preventScreenSaver 1 2>/dev/null
killall -STOP cvm 2>/dev/null
sleep 1
[ -n "$ROT" ] && echo 1 > "$ROT" 2>/dev/null
sleep 1

log "--- geometry (fbink -E) ---"
"$FB" -E -q -y 0 "probe" >> "$REP" 2>&1

"$FB" -c -q 2>/dev/null
"$FB" -q -S 4 -y 0 -x 1  "CLAUDE HUE" 2>/dev/null
"$FB" -q -S 4 -y 0 -x -12 "LIVING ROOM" 2>/dev/null
"$FB" -q -S 2 -y 3  -x 1 "Living Room Stripe      ON    100%" 2>/dev/null
"$FB" -q -S 2 -y 5  -x 1 "Sofa Floor Lamp         ON     45%" 2>/dev/null
"$FB" -q -S 2 -y 7  -x 1 "Window Lamp             ON     60%" 2>/dev/null
"$FB" -q -S 2 -y 9  -x 1 "Dining Table Lamp       off     --" 2>/dev/null
"$FB" -q -S 2 -y 11 -x 1 "Black Spot (3 bulbs)    off     --" 2>/dev/null
"$FB" -q -S 2 -P 45 -y 14 2>/dev/null
"$FB" -q -S 1 -y 0  -x 0  "TL" 2>/dev/null
"$FB" -q -S 1 -y -1 -x -3 "BR" 2>/dev/null
log "drew sample"
sleep 12
