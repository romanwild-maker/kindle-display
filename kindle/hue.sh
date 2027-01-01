#!/bin/sh
# hue.sh - control a Philips Hue Bridge from the Kindle, over the local network.
# One-time setup:
#   1) Put your Bridge IP in BRIDGE_IP below (Hue app > Settings > My Hue System).
#   2) Press the round button on the Bridge, then run:  sh hue.sh pair
#   3) Copy the "username" it prints into HUE_KEY below.
# Then:  sh hue.sh lights   (and we wire buttons to specific lights together)
BRIDGE_IP=""
HUE_KEY=""

C="curl -sk -m 10"                 # -k: the Bridge uses a self-signed certificate
V2="https://$BRIDGE_IP/clip/v2/resource"
H="hue-application-key: $HUE_KEY"

pair() {
  [ -n "$BRIDGE_IP" ] || { echo "Set BRIDGE_IP first."; return 1; }
  echo "Make sure you pressed the round button on the Bridge."
  $C -X POST "https://$BRIDGE_IP/api" -H 'Content-Type: application/json' \
     --data '{"devicetype":"claude-kindle#oasis","generateclientkey":true}'
  echo
  echo 'Copy the "username" value above into HUE_KEY.'
}

# --- CLIP v2 (square bridges) ---
lights() { $C -H "$H" "$V2/light"; }
groups() { $C -H "$H" "$V2/grouped_light"; }
scenes() { $C -H "$H" "$V2/scene"; }
# $1 = light|grouped_light , $2 = uuid
v2on()   { $C -H "$H" -X PUT "$V2/$1/$2" -H 'Content-Type: application/json' --data '{"on":{"on":true}}'; }
v2off()  { $C -H "$H" -X PUT "$V2/$1/$2" -H 'Content-Type: application/json' --data '{"on":{"on":false}}'; }
# $3 = brightness 0-100
v2bri()  { $C -H "$H" -X PUT "$V2/$1/$2" -H 'Content-Type: application/json' --data "{\"dimming\":{\"brightness\":$3}}"; }

# --- CLIP v1 fallback (older round bridges) ---
v1lights() { $C "https://$BRIDGE_IP/api/$HUE_KEY/lights"; }
# $1 = light id (integer) , $2 = true|false
v1set()    { $C -X PUT "https://$BRIDGE_IP/api/$HUE_KEY/lights/$1/state" --data "{\"on\":$2}"; }

cmd=$1; shift 2>/dev/null
case "$cmd" in
  pair) pair ;;
  lights) lights ;;
  groups) groups ;;
  scenes) scenes ;;
  on) v2on "$@" ;;
  off) v2off "$@" ;;
  bri) v2bri "$@" ;;
  v1lights) v1lights ;;
  v1set) v1set "$@" ;;
  *) echo "usage: sh hue.sh {pair|lights|groups|scenes|on TYPE UUID|off TYPE UUID|bri TYPE UUID N|v1lights|v1set ID true}" ;;
esac
