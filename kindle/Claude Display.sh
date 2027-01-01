#!/bin/sh
# Name: Claude Display
# Author: Claude
# Tap to start, tap again to stop. A restart of the Kindle also stops it.
DIR=/var/tmp/claude
PID=$DIR/pid
mkdir -p $DIR || exit 1

running() {
  [ -f $PID ] && grep -q "$DIR/loop.sh" "/proc/$(cat $PID)/cmdline" 2>/dev/null
}

if running; then
  kill "$(cat $PID)"; rm -f $PID
  lipc-set-prop com.lab126.powerd preventScreenSaver 0 2>/dev/null
  echo "Claude Display stopped."
  exit 0
fi

# The loop lives outside /mnt/us so the Kindle can still be used as a USB drive.
cat > $DIR/loop.sh <<'LOOP'
#!/bin/sh
DIR=/var/tmp/claude
URL=https://romanwild-maker.github.io/kindle-display
cd /
echo $$ > $DIR/pid
sleep 5     # let the library finish drawing first
while true; do
  lipc-set-prop com.lab126.powerd preventScreenSaver 1 2>/dev/null
  # Fetch the latest instructions; keep the last good copy if anything is wrong.
  if curl -sf -m 60 -o $DIR/new.sh "$URL/cycle.sh" &&
     [ "$(tail -n 1 $DIR/new.sh)" = "# end" ] && sh -n $DIR/new.sh 2>/dev/null; then
    mv $DIR/new.sh $DIR/cycle.sh
  else
    echo "$(date) could not fetch cycle.sh"
  fi
  [ -f $DIR/cycle.sh ] && sh $DIR/cycle.sh
  tail -n 200 $DIR/log > $DIR/log.tmp && cat $DIR/log.tmp > $DIR/log
  [ -d /mnt/us/documents ] && cp $DIR/log /mnt/us/claude-display.log 2>/dev/null
  sleep 900
done
LOOP

if command -v setsid >/dev/null 2>&1; then
  setsid sh $DIR/loop.sh >> $DIR/log 2>&1 < /dev/null &
else
  nohup sh $DIR/loop.sh >> $DIR/log 2>&1 < /dev/null &
fi
echo "Claude Display started. The page appears in a few seconds."
