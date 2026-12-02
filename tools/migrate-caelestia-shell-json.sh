#!/usr/bin/env bash
set -euo pipefail
for f in "$@"; do
    [ -f "$f" ] || { echo "skip (missing): $f"; continue; }
    jq -e . "$f" >/dev/null || { echo "skip (not JSON): $f"; continue; }
    cp -a "$f" "$f.pre-2.4.0"
    jq '
      (if (.notifs.fullscreen? | type) == "string"
         then .notifs.fullscreen |= (ascii_downcase | if . == "off" then "Off" else "On" end)
         else . end)
      | (if (.bar? | type) == "object" then .bar |= del(.status) else . end)
      | (if (.general.logo? | type) == "string"
         then .general.logo |= sub("^/home/[^/]+/"; "~/")
         else . end)
    ' "$f.pre-2.4.0" > "$f.tmp" && mv -f "$f.tmp" "$f"
    echo "migrated: $f"
done
