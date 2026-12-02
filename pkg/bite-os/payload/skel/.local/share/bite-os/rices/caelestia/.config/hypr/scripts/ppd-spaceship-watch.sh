#!/usr/bin/env bash
set -u

CACHE_DIR="$HOME/.cache/bite-os"
mkdir -p "$CACHE_DIR" 2>/dev/null

exec 9>"$CACHE_DIR/spaceship-watch.lock" 2>/dev/null || exec 9>/tmp/bite-spaceship-watch.lock
flock -n 9 || exit 0

HELPER="/usr/local/bin/bite-spaceship-power"
CHOOSER="$HOME/.config/hypr/scripts/spaceship-choose.sh"

apply() {  # $1 = profile, $2 = interactive? (1 = user-initiated press, 0 = silent startup)
    case "$1" in
        performance)
            if [ "${2:-0}" = 1 ] && [ -x "$CHOOSER" ]; then
                "$CHOOSER"   # chooser handles the scx gaming switch itself
            else
                sudo -n "$HELPER" ondemand 2>/dev/null || true
            fi
            ;;
        ?*)  # any non-empty, non-performance profile (balanced / power-saver)
            sudo -n "$HELPER" off 2>/dev/null || true
            if [ "${2:-0}" = 1 ]; then
                scxctl switch -s scx_lavd -m auto 2>/dev/null || true
            fi
            ;;
        *) : ;;  # empty = PPD not ready yet -> do nothing
    esac
}

last=""
for _ in $(seq 1 30); do
    last="$(powerprofilesctl get 2>/dev/null)"
    [ -n "$last" ] && break
    sleep 1
done
apply "$last" 0

while true; do
    cur="$(powerprofilesctl get 2>/dev/null)"
    if [ -n "$cur" ] && [ -n "$last" ] && [ "$cur" != "$last" ]; then
        apply "$cur" 1
    fi
    [ -n "$cur" ] && last="$cur"
    sleep 1
done
