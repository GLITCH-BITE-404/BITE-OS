#!/usr/bin/env bash

set -u

CACHE_DIR="$HOME/.cache/bite-os"
ALLOW="$CACHE_DIR/wallpaper-multi.allow"
INTERVAL="${1:-5}"
mkdir -p "$CACHE_DIR"

exec 8>"$CACHE_DIR/wallpaper-guard.lock"
flock -n 8 || exit 0

cleanup() { exit 0; }
trap cleanup INT TERM HUP

monitor_count() {
    local n
    n="$(hyprctl monitors 2>/dev/null | grep -cE '^Monitor ')"
    [[ "${n:-0}" =~ ^[0-9]+$ ]] && (( n >= 1 )) && echo "$n" || echo 1
}

reap_extras() {
    local name="$1" keep="$2"
    local rows; mapfile -t rows < <(ps -C "$name" -o etimes=,pid= 2>/dev/null | sort -n)
    local total=${#rows[@]}
    (( total <= keep )) && return 0

    local i pid
    for (( i=keep; i<total; i++ )); do
        pid="${rows[$i]##* }"
        kill -CONT "$pid" 2>/dev/null
        kill -TERM "$pid" 2>/dev/null
    done
    sleep 0.4
    for (( i=keep; i<total; i++ )); do
        pid="${rows[$i]##* }"
        kill -KILL "$pid" 2>/dev/null
    done
    echo "[wallpaper-guard] reaped $((total - keep)) extra $name (kept newest $keep)" >&2
}

while true; do
    if [[ ! -f "$ALLOW" ]]; then
        reap_extras mpvpaper  "$(monitor_count)"
        reap_extras hyprpaper 1
    fi
    sleep "$INTERVAL"
done
