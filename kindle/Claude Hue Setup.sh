#!/bin/sh
# Name: Claude Hue Setup
# Author: Claude
# ONE-TIME: press the round button on the Hue Bridge, THEN tap this in your library.
# It finds the bridge, creates an API key, and saves your rooms and lights to the
# Kindle's root for Claude to read. Safe to run more than once.
OUT=/mnt/us/claude-hue.txt
KEYF=/mnt/us/claude-hue-key.txt
: > "$OUT"
log(){ echo "$*" >> "$OUT"; }

# Optional: put your bridge IP here to skip auto-discovery (Hue app > Settings >
# My Hue System > the bridge).
IP=""
[ -z "$IP" ] && IP=$(curl -sk -m 20 https://discovery.meethue.com 2>/dev/null \
  | sed 's/},{/\n/g' | sed -n 's/.*"internalipaddress":"\([0-9.]*\)".*/\1/p' | head -1)
log "bridge ip: ${IP:-NONE}"
[ -z "$IP" ] && { log "No bridge found on the network. Put the IP in the IP= line and retry."; echo done; exit 0; }

KEY=""; [ -f "$KEYF" ] && KEY=$(cat "$KEYF")
if [ -z "$KEY" ]; then
  resp=$(curl -sk -m 15 -X POST "https://$IP/api" -H 'Content-Type: application/json' \
    --data '{"devicetype":"claude-kindle#oasis","generateclientkey":true}')
  log "pair response: $resp"
  KEY=$(printf '%s' "$resp" | sed -n 's/.*"username":"\([^"]*\)".*/\1/p')
  if [ -z "$KEY" ]; then
    log "No key yet -> press the round button on the bridge, then run this again."
    echo done; exit 0
  fi
  printf '%s' "$KEY" > "$KEYF"
fi
log "key saved"

log ""; log "=== ROOMS (v2) ==="
curl -sk -m 20 -H "hue-application-key: $KEY" "https://$IP/clip/v2/resource/room" >> "$OUT" 2>/dev/null
log ""; log "=== GROUPED LIGHTS (v2) ==="
curl -sk -m 20 -H "hue-application-key: $KEY" "https://$IP/clip/v2/resource/grouped_light" >> "$OUT" 2>/dev/null
log ""; log "=== LIGHTS (v2) ==="
curl -sk -m 20 -H "hue-application-key: $KEY" "https://$IP/clip/v2/resource/light" >> "$OUT" 2>/dev/null
log ""; log "=== DEVICES (v2) ==="
curl -sk -m 20 -H "hue-application-key: $KEY" "https://$IP/clip/v2/resource/device" >> "$OUT" 2>/dev/null
log ""; log "=== LIGHTS (v1 fallback) ==="
curl -sk -m 20 "https://$IP/api/$KEY/lights" >> "$OUT" 2>/dev/null
echo done
