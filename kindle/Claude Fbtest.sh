#!/bin/sh
# Name: Claude Fbtest
# Runs each fbink draw variant alone, logs output+rc to isolate the help-dump flag.
FB=/mnt/us/libkh/bin/fbink
OUT=/mnt/us/claude-fbtest.txt; : > "$OUT"
t(){ desc="$1"; shift
  echo "===== $desc" >> "$OUT"
  echo "CMD: $*" >> "$OUT"
  out=$("$FB" "$@" 2>&1); rc=$?
  echo "RC=$rc  BYTES=$(printf %s "$out" | wc -c)" >> "$OUT"
  echo "$out" | head -2 >> "$OUT"
  echo >> "$OUT"
  sleep 1
}
echo "fbink version:" >> "$OUT"; "$FB" -v >> "$OUT" 2>&1; echo >> "$OUT"
t "clear"            -c -q
t "font clear"       -F TERMINUS -c -q
t "S only"           -F TERMINUS -q -S 5 "HUE"
t "S x"              -F TERMINUS -q -S 5 -x 1 "HUE"
t "S y0"             -F TERMINUS -q -S 5 -y 0 "HUE"
t "S Y40"            -F TERMINUS -q -S 5 -Y 40 "HUE"
t "S y0 Y40"         -F TERMINUS -q -S 5 -y 0 -Y 40 "HUE"
t "S y0 Y40 x1 full" -F TERMINUS -q -S 5 -y 0 -Y 40 -x 1 "HUE"
t "footer y-1"       -F TERMINUS -q -S 2 -y -1 -x 1 "footer text"
t "S4 light"         -F TERMINUS -q -S 4 -y 0 -Y 340 -x 1 "Window Lamp"
echo "DONE" >> "$OUT"
