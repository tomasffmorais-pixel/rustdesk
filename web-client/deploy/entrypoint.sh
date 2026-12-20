#!/bin/sh
set -eu

: "${DOMAIN:?Set DOMAIN in the deploy/.env file}"

# hbbs creates this public key on first start. Do not start the browser client
# with an empty key: that would make peer identity unverifiable.
i=0
while [ ! -s /rustdesk-data/id_ed25519.pub ]; do
    i=$((i + 1))
    if [ "$i" -ge 90 ]; then
        echo "RustDesk public key not found at /rustdesk-data/id_ed25519.pub." >&2
        echo "Check that hbbs started and shares the deploy/data directory." >&2
        exit 1
    fi
    sleep 1
done

SERVER_KEY="$(tr -d '\r\n' < /rustdesk-data/id_ed25519.pub)"
ID_SERVER="${RD_ID_SERVER:-wss://${DOMAIN}}"
API_SERVER="${RD_API_SERVER:-}"
RELAY_SERVER="${RD_RELAY_SERVER:-}"
ICE_SERVERS="${RD_ICE_SERVERS:-}"
FORCE="${RD_CONFIG_FORCE:-false}"

CONFIG="$(jq -cn \
    --arg idServer "$ID_SERVER" \
    --arg apiServer "$API_SERVER" \
    --arg relayServer "$RELAY_SERVER" \
    --arg key "$SERVER_KEY" \
    --arg iceServers "$ICE_SERVERS" \
    --argjson force "$FORCE" \
    '{idServer:$idServer,apiServer:$apiServer,relayServer:$relayServer,key:$key,iceServers:$iceServers,force:$force}')"

printf 'window.RD_CONFIG = %s;\n' "$CONFIG" > /srv/web/rd-config.js
exec caddy run --config /etc/caddy/Caddyfile --adapter caddyfile
