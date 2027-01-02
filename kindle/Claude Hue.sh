#!/bin/sh
# Name: Claude Hue
# Hue remote. Tap lamp name=on/off, tap bar=brightness, All Lights ON/OFF = all rooms.
# Buttons 104=exit, 109=reading light. Landscape, no auto-rotate/console.
exec >/dev/null 2>&1
FB=/mnt/us/libkh/bin/fbink; EV=/mnt/us/libkh/bin/evgrab; FONT="-F TERMINUS"; P=com.lab126.powerd
KEY=$(cat /mnt/us/claude-hue-key.txt 2>/dev/null)
IP=$(cat /mnt/us/claude-hue-ip.txt 2>/dev/null); [ -z "$IP" ] && IP=10.0.0.177
HDR="hue-application-key: $KEY"; LIGHT="https://$IP/clip/v2/resource/light"
DIR=/tmp/claudehue; FIFO=$DIR/ev; ZONES=$DIR/zones; CACHE=$DIR/cache; LOG=/mnt/us/claude-hue.log
rm -rf "$DIR"; mkdir -p "$DIR"; : > "$LOG"; log(){ echo "$(date +%H:%M:%S) $*" >> "$LOG"; }; MAINPID=$$
ROOMS="Living Room|Office|Bedroom"; SAVED_FL=""; BARCOL=27; BARN=20; BARL=810; BARR=1410
DIV="-----------------------------------------------------------------------------------------------------------------------------------------------------------"
ALL_UUIDS="c7e5e7f5-6584-465f-b374-288fd34d6d92 bc305a6e-1f3e-49b7-ac5e-1759c835e91f 866cb8e0-3cae-4259-a3cb-323f597e7de1 186cc797-47a9-46fb-874a-ea4beb2116fa 6e098701-df9a-4cb2-9b32-39e2dbae31d6 eecf7292-7fbe-4534-93c3-a5cd2f7f9840 22805344-8e7a-48c1-8a17-a3d7a35b9922 d45cb13f-6308-446e-8d63-e6e073ceebfd d3a696d0-5630-434d-974e-13eb927aaf1e faccf540-1464-4f64-b999-fa800f0a9601 0c87fe3c-0c07-4868-acb6-688d56de405f 95bc35cb-cea8-4497-b40c-98f08a5bb1f3 5bc7ee66-1e9d-40d9-8f0d-d9ae32d3f51c ba3052df-4521-4c5a-ab90-fe34fb30fe89 5d2b563f-33a0-4e9f-adef-030d53459925 1315bb62-43e3-4220-a377-5aa591b2176b"
controls(){
 case "$1" in
  "Living Room") printf '%s\n' \
    "Living Room Stripe;22805344-8e7a-48c1-8a17-a3d7a35b9922" \
    "Window Lamp;c7e5e7f5-6584-465f-b374-288fd34d6d92" \
    "Dining Table Lamp;bc305a6e-1f3e-49b7-ac5e-1759c835e91f" \
    "Sofa Floor Lamp;866cb8e0-3cae-4259-a3cb-323f597e7de1" \
    "Black Spot;186cc797-47a9-46fb-874a-ea4beb2116fa,6e098701-df9a-4cb2-9b32-39e2dbae31d6,eecf7292-7fbe-4534-93c3-a5cd2f7f9840" ;;
  "Bedroom") printf '%s\n' \
    "Bedroom Table Lamp;d45cb13f-6308-446e-8d63-e6e073ceebfd" \
    "White Spot;d3a696d0-5630-434d-974e-13eb927aaf1e,faccf540-1464-4f64-b999-fa800f0a9601,0c87fe3c-0c07-4868-acb6-688d56de405f" \
    "Nightstand Lamp;95bc35cb-cea8-4497-b40c-98f08a5bb1f3" ;;
  "Office") printf '%s\n' \
    "Office Stripe;5d2b563f-33a0-4e9f-adef-030d53459925" \
    "Bulb;5bc7ee66-1e9d-40d9-8f0d-d9ae32d3f51c" \
    "Flood Lamp;ba3052df-4521-4c5a-ab90-fe34fb30fe89" ;;
  "Balcony") printf '%s\n' \
    "String Lights;1315bb62-43e3-4220-a377-5aa591b2176b" ;;
 esac
}
get_state(){ j=$(curl -sk -m 4 -H "$HDR" "$LIGHT/$1" 2>/dev/null)
  if echo "$j" | grep -q '"on":true'; then o=on; else o=off; fi
  b=$(echo "$j" | grep -o '"brightness":[0-9]*' | head -1 | grep -o '[0-9]*$'); [ -z "$b" ] && b=0; echo "$o $b"; }
set_on(){ curl -sk -m 4 -X PUT -H "$HDR" -H 'Content-Type: application/json' "$LIGHT/$1" --data "{\"on\":{\"on\":$2}}" >/dev/null 2>&1; }
set_bri(){ curl -sk -m 4 -X PUT -H "$HDR" -H 'Content-Type: application/json' "$LIGHT/$1" --data "{\"on\":{\"on\":true},\"dimming\":{\"brightness\":$2}}" >/dev/null 2>&1; }
cstate(){ awk -F'|' -v n="$1" '$1==n{print $2" "$3; exit}' "$CACHE" 2>/dev/null; }
set_cache(){ t="$DIR/c.tmp"; : > "$t"
  while IFS='|' read n o b; do if [ "$n" = "$1" ]; then echo "$n|$2|$3" >> "$t"; else echo "$n|$o|$b" >> "$t"; fi; done < "$CACHE"; mv "$t" "$CACHE"; }
set_cache_all(){ t="$DIR/c.tmp"; : > "$t"
  while IFS='|' read n o b; do echo "$n|$1|$b" >> "$t"; done < "$CACHE"; mv "$t" "$CACHE"; }
load_room(){ : > "$CACHE"
  controls "$CUR" | while IFS=';' read name uuids; do [ -z "$name" ] && continue
    first=${uuids%%,*}; set -- $(get_state "$first"); echo "$name|$1|$2" >> "$CACHE"; done; }
barstr(){ b=$1; pos=$(( (b + 2) / 5 )); [ "$pos" -lt 1 ] && pos=1; [ "$pos" -gt "$BARN" ] && pos=$BARN
  o=""; k=1; while [ "$k" -le "$BARN" ]; do if [ "$k" = "$pos" ]; then o="${o}O"; else o="${o}-"; fi; k=$((k+1)); done; printf '%s' "$o"; }
draw_row(){ ry=$1; st=$2; br=$3
  if [ "$st" = on ]; then s="ON "; else s="off"; fi
  "$FB" $FONT -q -S 4 -y 0 -Y "$ry" -x 22 -- "$s" 2>/dev/null
  "$FB" $FONT -q -S 4 -y 0 -Y "$ry" -x $BARCOL -- "$(barstr "$br")" 2>/dev/null; }
toggle_fl(){ cur=$(lipc-get-prop -i $P flIntensity 2>/dev/null); [ -z "$cur" ] && cur=0
  if [ "$cur" -gt 0 ] 2>/dev/null; then SAVED_FL=$cur; lipc-set-prop -i $P flIntensity 0 2>/dev/null; log "fl off"
  else nv=${SAVED_FL:-8}; lipc-set-prop -i $P flIntensity "$nv" 2>/dev/null; log "fl on $nv"; fi; }
all_lights(){ for u in $ALL_UUIDS; do set_on "$u" "$1" & done; }
ROT=/sys/class/graphics/fb0/rotate; ORIG=$(cat "$ROT" 2>/dev/null); G1=""; G2=""; G3=""; G4=""; WPID=""
LIGL=com.lab126.winmgr.ligl
flashclear(){ "$FB" -f -c -q 2>/dev/null; }
con_off(){ for c in /sys/class/vtconsole/vtcon*/bind; do echo 0 > "$c" 2>/dev/null; done; }
con_on(){  for c in /sys/class/vtconsole/vtcon*/bind; do echo 1 > "$c" 2>/dev/null; done; }
accel_off(){ lipc-set-prop -i $LIGL enable_accel 0 2>/dev/null
  "$EV" /dev/input/event7 A > /dev/null 2>&1 & G3=$!
  "$EV" /dev/input/event8 A > /dev/null 2>&1 & G4=$!; }
accel_on(){ [ -n "$G3" ] && kill "$G3" 2>/dev/null; [ -n "$G4" ] && kill "$G4" 2>/dev/null
  lipc-set-prop -i $LIGL enable_accel 1 2>/dev/null; }
cleanup(){ log cleanup; accel_on; con_on
  [ -n "$WPID" ] && kill "$WPID" 2>/dev/null; [ -n "$G1" ] && kill "$G1" 2>/dev/null; [ -n "$G2" ] && kill "$G2" 2>/dev/null
  lipc-set-prop $P preventScreenSaver 0 2>/dev/null
  [ -n "$ORIG" ] && echo "$ORIG" > "$ROT" 2>/dev/null; "$FB" -c -q 2>/dev/null; }
trap cleanup INT TERM EXIT; CUR="Living Room"
measure_bar(){ unset lastRect_Left lastRect_Width
  eval "$("$FB" $FONT -E -q -S 4 -y 0 -Y 1100 -x $BARCOL -- "--------------------" 2>/dev/null | grep '^lastRect_')"
  [ -n "$lastRect_Left" ] && BARL=$lastRect_Left
  [ -n "$lastRect_Width" ] && BARR=$((BARL + lastRect_Width)); log "bar px $BARL..$BARR"; }
draw(){
  : > "$ZONES"; "$FB" $FONT -c -q 2>/dev/null
  "$FB" $FONT -q -S 4 -y 0 -Y 26 -x 1 -- "HUE" 2>/dev/null
  oIFS=$IFS; IFS='|'; set -- $ROOMS; IFS=$oIFS
  i=0
  for r in "$@"; do
    if [ "$r" = "$CUR" ]; then label="[$r]"; else label="$r"; fi
    "$FB" $FONT -q -S 4 -y 0 -Y 104 -x $((2 + i*16)) -- "$label" 2>/dev/null
    echo "tab|$r||70|$((i*420))|$(((i+1)*420))|185|0|0" >> "$ZONES"
    i=$((i + 1))
  done
  "$FB" $FONT -q -S 1 -y 0 -Y 200 -x 1 -- "$DIV" 2>/dev/null
  y=250
  controls "$CUR" | while IFS=';' read name uuids; do
    [ -z "$name" ] && continue
    set -- $(cstate "$name"); st=$1; br=$2
    "$FB" $FONT -q -S 4 -y 0 -Y $y -x 1 -- "$name" 2>/dev/null
    draw_row "$y" "$st" "$br"
    echo "light|$name|$uuids|$((y - 20))|0|9999|$((y + 96))|$y|$BARL|$BARR" >> "$ZONES"
    y=$((y + 116))
  done
  nlamp=$(controls "$CUR" | grep -c ';')
  ay=$((250 + nlamp * 116 + 16))
  "$FB" $FONT -q -S 1 -y 0 -Y $ay -x 1 -- "$DIV" 2>/dev/null
  ly=$((ay + 46))
  "$FB" $FONT -q -S 4 -y 0 -Y $ly -x 1 -- "All Lights" 2>/dev/null
  "$FB" $FONT -q -S 4 -y 0 -Y $ly -x 20 -- "[ ON ]" 2>/dev/null
  "$FB" $FONT -q -S 4 -y 0 -Y $ly -x 29 -- "[ OFF ]" 2>/dev/null
  echo "allon|||$((ly - 24))|540|800|$((ly + 96))|0|0|0" >> "$ZONES"
  echo "alloff|||$((ly - 24))|800|1150|$((ly + 96))|0|0|0" >> "$ZONES"
  "$FB" $FONT -q -S 2 -y -1 -x 1 -- "tap name=on/off   tap bar=brightness   tap room=switch   buttons: exit/light" 2>/dev/null
  log "draw done room=$CUR"
}
hit(){ lx=$1; ly=$2
  while IFS='|' read kind name uuids t l r b rowy barL barR; do
    [ -z "$kind" ] && continue
    if [ "$lx" -ge "$l" ] && [ "$lx" -le "$r" ] && [ "$ly" -ge "$t" ] && [ "$ly" -le "$b" ]; then
      case "$kind" in
        tab) [ "$name" = "$CUR" ] && return 0; CUR="$name"; log "tab -> $name"; load_room; draw; return 0;;
        allon) all_lights true; set_cache_all on; draw; log "ALL on"; return 0;;
        alloff) all_lights false; set_cache_all off; draw; log "ALL off"; return 0;;
        light)
          set -- $(cstate "$name"); cur=$1; cbr=$2
          if [ "$lx" -ge "$barL" ] && [ "$barR" -gt "$barL" ]; then
            rel=$((lx - barL)); [ "$rel" -lt 0 ] && rel=0; span=$((barR - barL))
            nb=$(( rel * 100 / span )); nb=$(( (nb + 2) / 5 * 5 )); [ "$nb" -lt 5 ] && nb=5; [ "$nb" -gt 100 ] && nb=100
            for u in $(echo "$uuids" | tr ',' ' '); do set_bri "$u" "$nb"; done
            set_cache "$name" on "$nb"; draw_row "$rowy" on "$nb"; log "bri $name -> $nb"
          else
            if [ "$cur" = on ]; then nv=false; ns=off; else nv=true; ns=on; fi
            for u in $(echo "$uuids" | tr ',' ' '); do set_on "$u" "$nv"; done
            set_cache "$name" "$ns" "$cbr"; draw_row "$rowy" "$ns" "$cbr"; log "toggle $name -> $ns"
          fi
          return 0;;
      esac
    fi
  done < "$ZONES"; log "no hit $lx,$ly"; return 0; }
mkfifo "$FIFO"
con_off; accel_off
"$EV" /dev/input/event9 T > "$FIFO" 2>/dev/null & G1=$!
"$EV" /dev/input/event4 B > "$FIFO" 2>/dev/null & G2=$!
( sleep 300
  accel_on; con_on; lipc-set-prop $P preventScreenSaver 0 2>/dev/null
  [ -n "$ORIG" ] && echo "$ORIG" > "$ROT" 2>/dev/null; "$FB" -c -q 2>/dev/null
  kill -TERM "$MAINPID" 2>/dev/null; sleep 2; kill -KILL "$MAINPID" 2>/dev/null
  kill -KILL "$G1" "$G2" "$G3" "$G4" 2>/dev/null ) & WPID=$!
lipc-set-prop $P preventScreenSaver 1 2>/dev/null
sleep 1; [ -n "$ORIG" ] && echo 1 > "$ROT" 2>/dev/null; sleep 1
flashclear; measure_bar
load_room; draw
cp "$ZONES" /mnt/us/claude-zones.txt 2>/dev/null
log "loop start"
tx=-1; ty=-1; down=0
while read lbl t c v; do
  if [ "$lbl" = B ]; then
    log "BTN t=$t c=$c v=$v"
    if [ "$t" = 1 ] && [ "$v" = 1 ]; then
      if [ "$c" = 104 ]; then break; elif [ "$c" = 109 ]; then toggle_fl; fi
    fi; continue
  fi
  if [ "$lbl" = T ] && [ "$t" = 1 ] && [ "$c" = 330 ]; then
    if [ "$v" = 1 ]; then down=1; tx=-1; ty=-1
    else if [ "$down" = 1 ] && [ "$tx" -ge 0 ] && [ "$ty" -ge 0 ]; then lx=$ty; ly=$((1258 - tx)); log "tap $tx,$ty -> $lx,$ly"; hit "$lx" "$ly"; fi; down=0; fi
  elif [ "$lbl" = T ] && [ "$t" = 3 ] && [ "$c" = 53 ]; then tx=$v
  elif [ "$lbl" = T ] && [ "$t" = 3 ] && [ "$c" = 54 ]; then ty=$v
  fi
done < "$FIFO"
log "loop ended"
