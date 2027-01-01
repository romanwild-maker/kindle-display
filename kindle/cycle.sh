#!/bin/sh
# One pass of the display, fetched and run by "Claude Display" every 15 minutes.
# Edit this file in the repo to change what the Kindle does.
DIR=/var/tmp/claude
URL=https://romanwild-maker.github.io/kindle-display
SIDE=left        # left or right: which way the picture is turned

IMG=$DIR/display.png
if curl -sf -m 60 -o $IMG.new "$URL/display-$SIDE.png" &&
   [ "$(dd if=$IMG.new bs=1 skip=1 count=3 2>/dev/null)" = "PNG" ]; then
  if cmp -s $IMG.new $IMG; then flash=""; else flash="-f"; fi
  mv $IMG.new $IMG
else
  echo "$(date) no new picture, keeping the last one"
  flash=""
fi
# A full refresh clears ghosting, but is only needed when the picture changed.
[ -f $IMG ] && eips $flash -g $IMG > /dev/null
echo "$(date) shown, battery $(lipc-get-prop com.lab126.powerd battLevel 2>/dev/null)%"
# end
