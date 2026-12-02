#!/usr/bin/env bash

SERVER_URL="${GLITCH_UPDATE_URL:-https://updates.glitchbite.local/check}"
ICON="system-software-update"
APP="GLITCH BITE"

if curl -fsS --max-time 4 "$SERVER_URL" >/dev/null 2>&1; then
    notify-send -a "$APP" -i "$ICON" "Update check" "Connected — fetching update info."
else
    notify-send -a "$APP" -i "$ICON" "GLITCH BITE updates" \
        "sorry, no servers are online yet."
fi
