#!/bin/sh
# Name: Claude Draw Test
# Author: Claude
# Captures FBInk's capabilities and draws a sample screen so Claude can calibrate
# the live Hue remote. Hold the Kindle in LANDSCAPE and photograph the result.
FB=/mnt/us/libkh/bin/fbink
OUT=/mnt/us/claude-fbink.txt
{
  echo "=== which ==="; ls -l "$FB" 2>&1
  echo "=== version ==="; "$FB" --version 2>&1
  echo "=== eink/state ==="; "$FB" -e 2>&1
  echo "=== help ==="; "$FB" --help 2>&1
} > "$OUT" 2>&1

# sample draw: clear, then a few lines. Try a couple of rotations so we can see
# which way text comes out relative to landscape.
"$FB" -c 2>/dev/null
"$FB" -y 1 "CLAUDE HUE  -  Living Room" 2>/dev/null
"$FB" -y 3 "Living Room Stripe   ON  100%" 2>/dev/null
"$FB" -y 4 "Sofa Floor Lamp      ON   45%" 2>/dev/null
"$FB" -y 5 "Black Spot (3)       OFF" 2>/dev/null
"$FB" -y 7 "[ tap a row to toggle - hold to dim ]" 2>/dev/null
echo "Done. Plug in and send Claude the photo + claude-fbink.txt."
