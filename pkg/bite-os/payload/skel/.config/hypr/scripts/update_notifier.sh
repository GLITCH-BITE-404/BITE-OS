#!/usr/bin/env bash

source "$(dirname "${BASH_SOURCE[0]}")/caching.sh"

INTERVAL=600

CACHE_FILE="$QS_CACHE_UPDATER/notified_version"
PENDING_FILE="$QS_CACHE_UPDATER/update_pending"

while true; do
    LOCAL_VERSION=$(source ~/.local/state/imperative-dots-version 2>/dev/null && echo "$LOCAL_VERSION")
    LOCAL_VERSION=${LOCAL_VERSION:-"Unknown"}
    
    REMOTE_VERSION=$(curl -m 5 -s https://raw.githubusercontent.com/ilyamiro/imperative-dots/master/install.sh | grep '^DOTS_VERSION=' | cut -d'"' -f2)

    if [[ -n "$REMOTE_VERSION" && "$LOCAL_VERSION" != "Unknown" && "$LOCAL_VERSION" != "$REMOTE_VERSION" ]]; then
        
        NEWEST=$(printf '%s\n' "$LOCAL_VERSION" "$REMOTE_VERSION" | sort -V | tail -n1)
        
        if [[ "$NEWEST" == "$REMOTE_VERSION" ]]; then
            
            touch "$PENDING_FILE"
            
            if [[ ! -f "$CACHE_FILE" ]] || [[ "$(cat "$CACHE_FILE")" != "$REMOTE_VERSION" ]]; then
                
                echo "$REMOTE_VERSION" > "$CACHE_FILE"

                notify-send -t 15000 -a 'Imperative Dots' -u normal 'Update Available' "A new version ($REMOTE_VERSION) is ready! Click the update icon in the topbar to install."
                
            fi
        fi
    else
        rm -f "$PENDING_FILE"
    fi

    sleep "$INTERVAL"
done
