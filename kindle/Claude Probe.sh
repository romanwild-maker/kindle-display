#!/bin/sh
# Name: Claude Probe
# Safe read-only probe: input devices + orientation/accelerometer controls.
OUT=/mnt/us/claude-probe.txt; : > "$OUT"
echo "===== /proc/bus/input/devices =====" >> "$OUT"
cat /proc/bus/input/devices >> "$OUT" 2>&1
echo >> "$OUT"; echo "===== current rotate =====" >> "$OUT"
cat /sys/class/graphics/fb0/rotate >> "$OUT" 2>&1
echo "===== winmgr props =====" >> "$OUT"
for p in orientationLock orientation accelerometer rotationLock; do
  echo "winmgr.$p = $(lipc-get-prop com.lab126.winmgr $p 2>&1)" >> "$OUT"
done
echo "===== lipc properties of winmgr =====" >> "$OUT"
lipc-get-prop -a com.lab126.winmgr >> "$OUT" 2>&1
echo "===== accelerometer service props =====" >> "$OUT"
lipc-get-prop -a com.lab126.accelerometer >> "$OUT" 2>&1
echo "===== lipc all services (grep rot/accel/orient) =====" >> "$OUT"
lipc-probe -a 2>/dev/null | grep -iE 'rot|accel|orient|winmgr' >> "$OUT" 2>&1
echo DONE >> "$OUT"
