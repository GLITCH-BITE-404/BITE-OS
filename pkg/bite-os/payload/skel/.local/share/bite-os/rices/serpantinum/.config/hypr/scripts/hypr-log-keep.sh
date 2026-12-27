#!/usr/bin/env bash

set -u
umask 077

run="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/hypr/${HYPRLAND_INSTANCE_SIGNATURE:?}"
dir="${XDG_STATE_HOME:-$HOME/.local/state}/bite-os/logs"
pid="$(head -n1 "$run/hyprland.lock")"

mkdir -p "$dir"
ls -1t "$dir"/hyprland-*.log 2>/dev/null | tail -n +5 | xargs -r rm -f --

tail -n +1 --pid="$pid" -F "$run/hyprland.log" 2>/dev/null \
    | grep --line-buffered -E '^(WARN|ERR|CRIT)' \
    > "$dir/hyprland-$(date +%Y%m%d-%H%M%S).log"
