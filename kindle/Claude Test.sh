#!/bin/sh
# Name: Claude Test
# Author: Claude
# Checks what this Kindle can do. Changes nothing permanently.
OUT=/mnt/us/claude-test.txt
URL=https://romanwild-maker.github.io/kindle-display
P=com.lab126.powerd
get() { lipc-get-prop "$1" "$2" 2>/dev/null || echo "n/a"; }
say() { echo "$*"; echo "$*" >> "$OUT"; }

: > "$OUT"
say "Claude Test"
for t in curl eips fbink setsid; do
  command -v $t >/dev/null 2>&1 && say "$t: yes" || say "$t: NO"
done
say "Battery: $(get $P battLevel)%"
say "Light: $(get $P flIntensity) of $(get $P flMaxIntensity), auto $(get $P flAuto)"

code=$(curl -s -m 30 -o /dev/null -w '%{http_code}' "$URL/cycle.sh" 2>/dev/null)
say "Internet: curl exit $?, HTTP $code"

# Light: off, medium, off, then back to how it was.
auto=$(get $P flAuto); level=$(get $P flIntensity)
if [ "$level" != "n/a" ]; then
  say "Watch the light: off, on, off"
  lipc-set-prop $P flAuto 0 2>/dev/null
  for v in 0 12 0; do
    lipc-set-prop $P flIntensity $v 2>/dev/null; sleep 2
    say "  set $v, reads $(get $P flIntensity)"
  done
  lipc-set-prop $P flIntensity "$level" 2>/dev/null
  [ "$auto" != "n/a" ] && lipc-set-prop $P flAuto "$auto" 2>/dev/null
fi

# Ambient light sensor: the name differs between models, so list candidates.
say "Light sensor candidates:"
find /sys/devices /sys/class /sys/bus -maxdepth 8 2>/dev/null |
  grep -iE '/[^/]*(lux|als|illum|ambient)[^/]*$' | head -n 12 > /tmp/claude-als
while read -r f; do
  [ -f "$f" ] && [ -r "$f" ] && say "  $f = $(head -c 40 "$f" 2>/dev/null | tr '\n' ' ')"
done < /tmp/claude-als
say "  details in claude-test.txt"
{ echo "--- all candidates"; cat /tmp/claude-als
  echo "--- powerd"; lipc-probe -v $P 2>&1
  echo "--- screen"; eips -i 2>&1; } >> "$OUT"
rm -f /tmp/claude-als
echo "Done."
