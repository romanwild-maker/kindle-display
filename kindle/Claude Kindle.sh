#!/bin/sh
# Name: Claude Kindle
# Author: Claude
# Appliance launcher. Boots into a selection screen; pick a mode, run it.
# Page-turn buttons:
#   Selection screen : button A = Daily Display , button B = Hue Control
#   While running     : button A = toggle auto-brightness , button B = back to selection
# Exit appliance mode by restarting the Kindle.
DIR=/var/tmp/claude; mkdir -p "$DIR"
URL=https://romanwild-maker.github.io/kindle-display
SIDE=left
HUE=/mnt/us/documents/hue.sh
STATE=$DIR/state
BTN=$DIR/btn
LPID=$DIR/light.pid
STOP=$DIR/stop

# ---- confirm these two button codes with "Claude Input Probe" tomorrow ----
CODE_A=104
CODE_B=109
# --------------------------------------------------------------------------

find_button_dev() {
  for d in /sys/class/input/event*; do
    [ -e "$d" ] || continue
    n=$(cat "$d/device/name" 2>/dev/null)
    case "$n" in *utton*|*gpio*|*whitney*) echo "/dev/input/$(basename "$d")"; return ;; esac
  done
}

appliance_on() {
  stop lab126_gui 2>/dev/null; stop framework 2>/dev/null; stop pillow 2>/dev/null
  lipc-set-prop com.lab126.powerd preventScreenSaver 1 2>/dev/null
  sleep 2
}
appliance_off() {
  stop_light
  lipc-set-prop com.lab126.powerd preventScreenSaver 0 2>/dev/null
  start pillow 2>/dev/null; start framework 2>/dev/null; start lab126_gui 2>/dev/null
}
trap 'rm -f "$STOP"; appliance_off; exit 0' INT TERM

light_running() { [ -f "$LPID" ] && kill -0 "$(cat "$LPID" 2>/dev/null)" 2>/dev/null; }
stop_light() { [ -f "$LPID" ] && kill "$(cat "$LPID")" 2>/dev/null; rm -f "$LPID"; }
start_light() {
  cat > $DIR/light-loop.sh <<'LOOP'
#!/bin/sh
P=com.lab126.powerd; DIR=/var/tmp/claude
echo $$ > $DIR/light.pid
level_for() { lux=$1
  if   [ "$lux" -lt 5 ];   then echo 14
  elif [ "$lux" -lt 30 ];  then echo 10
  elif [ "$lux" -lt 100 ]; then echo 5
  elif [ "$lux" -lt 400 ]; then echo 2
  else echo 0; fi; }
lipc-set-prop $P flAuto 0 2>/dev/null
last=-1
while true; do
  lux=$(lipc-get-prop $P alsLux 2>/dev/null); case "$lux" in ''|*[!0-9]*) lux=0;; esac
  want=$(level_for "$lux")
  [ "$want" != "$last" ] && { lipc-set-prop $P flIntensity "$want" 2>/dev/null; last=$want; }
  sleep 20
done
LOOP
  if command -v setsid >/dev/null 2>&1; then setsid sh $DIR/light-loop.sh </dev/null >/dev/null 2>&1 &
  else nohup sh $DIR/light-loop.sh </dev/null >/dev/null 2>&1 & fi
}
toggle_light() { if light_running; then stop_light; else start_light; fi; }

show_screen() {
  name=$1; [ "$name" = daily ] && name=display
  img=$DIR/$name.png
  if curl -sf -m 60 -o "$img.new" "$URL/$name-$SIDE.png" &&
     [ "$(dd if="$img.new" bs=1 skip=1 count=3 2>/dev/null)" = "PNG" ]; then mv "$img.new" "$img"; fi
  [ -f "$img" ] && eips -f -g "$img" >/dev/null 2>&1
}

watch_buttons() {
  dev=$(find_button_dev); [ -n "$dev" ] || return
  od -An -tx1 -w16 < "$dev" 2>/dev/null | while read -r b0 b1 b2 b3 b4 b5 b6 b7 b8 b9 b10 b11 b12 b13 b14 b15; do
    [ "$b8" = "01" ] && [ "$b9" = "00" ] || continue
    [ "$b12" = "01" ] || continue
    code=$(( 0x$b11 * 256 + 0x$b10 ))
    [ "$code" = "$CODE_A" ] && echo A > "$BTN"
    [ "$code" = "$CODE_B" ] && echo B > "$BTN"
  done
}

awake() { lipc-set-prop com.lab126.powerd preventScreenSaver "$1" 2>/dev/null; }

# Power model: Daily Display and the menu stay awake; Hue Control is allowed to sleep
# (e-ink holds its image), so the remote lasts on battery. A hardware-button press wakes it,
# then touch controls the lights. TODO on device: confirm the wake button, read the waking
# press as an input event, map touch zones to lights, and re-sleep after a short idle.
handle_press() {
  st=$(cat "$STATE" 2>/dev/null)
  case "$st" in
    menu)  if [ "$1" = A ]; then echo daily > "$STATE"; awake 1; show_screen daily; dtick=0
           else echo hue > "$STATE"; awake 0; show_screen hue; fi ;;
    daily|hue) if [ "$1" = A ]; then toggle_light
               else echo menu > "$STATE"; awake 1; show_screen menu; fi ;;
  esac
}

appliance_on
rm -f "$BTN" "$STOP"; echo menu > "$STATE"; show_screen menu
watch_buttons & WPID=$!
dtick=0
while [ ! -f "$STOP" ]; do
  [ -f "$BTN" ] && { p=$(cat "$BTN"); rm -f "$BTN"; handle_press "$p"; }
  [ "$(cat "$STATE" 2>/dev/null)" = daily ] && { dtick=$((dtick+1)); [ "$dtick" -ge 450 ] && { show_screen daily; dtick=0; }; }
  sleep 2
done
kill "$WPID" 2>/dev/null
appliance_off
