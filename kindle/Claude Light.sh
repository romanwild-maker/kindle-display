#!/bin/sh
# Name: Claude Light
# Author: Claude
# Auto-brightness: sets the front light from the ambient light sensor.
# Tap to start, tap again to stop. A Kindle restart also stops it.
# Front light range on this Kindle is 0-24; sensor read via alsLux.
DIR=/var/tmp/claude
PID=$DIR/light.pid
mkdir -p "$DIR" || exit 1

running() { [ -f "$PID" ] && kill -0 "$(cat "$PID" 2>/dev/null)" 2>/dev/null; }

if running; then
  kill "$(cat "$PID")" 2>/dev/null; rm -f "$PID"
  echo "Claude Light stopped. Front light left where it is."
  exit 0
fi

# The loop runs outside /mnt/us so the Kindle still works as a USB drive.
cat > $DIR/light-loop.sh <<'LOOP'
#!/bin/sh
P=com.lab126.powerd
DIR=/var/tmp/claude
echo $$ > $DIR/light.pid

# ---- tune these: room brightness (lux) -> front light level (0-24) ----
level_for() {
  lux=$1
  if   [ "$lux" -lt 5 ];   then echo 14   # dark room: light up so it's readable
  elif [ "$lux" -lt 30 ];  then echo 10
  elif [ "$lux" -lt 100 ]; then echo 5
  elif [ "$lux" -lt 400 ]; then echo 2
  else                          echo 0    # bright room: front light off
  fi
}
# -----------------------------------------------------------------------

lipc-set-prop $P flAuto 0 2>/dev/null   # turn off Amazon's own auto-brightness
last=-1
while true; do
  lux=$(lipc-get-prop $P alsLux 2>/dev/null)
  case "$lux" in ''|*[!0-9]*) lux=0 ;; esac
  want=$(level_for "$lux")
  if [ "$want" != "$last" ]; then
    lipc-set-prop $P flIntensity "$want" 2>/dev/null
    last=$want
    echo "$(date) lux $lux -> light $want" >> $DIR/light.log
  fi
  sleep 20
done
LOOP

if command -v setsid >/dev/null 2>&1; then
  setsid sh $DIR/light-loop.sh < /dev/null >> $DIR/light.log 2>&1 &
else
  nohup sh $DIR/light-loop.sh < /dev/null >> $DIR/light.log 2>&1 &
fi
echo "Claude Light started. The front light now follows the room."
