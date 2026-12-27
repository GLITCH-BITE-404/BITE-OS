#!/bin/bash

set -u

if pgrep -x qs >/dev/null || pgrep -x quickshell >/dev/null; then
    pkill -TERM -x qs 2>/dev/null || true
    pkill -TERM -x quickshell 2>/dev/null || true
    for _ in 1 2 3 4 5; do
        pgrep -x qs >/dev/null || pgrep -x quickshell >/dev/null || break
        sleep 0.1
    done
    pkill -KILL -x qs 2>/dev/null || true
    pkill -KILL -x quickshell 2>/dev/null || true
fi

setsid -f qs -c caelestia -n -d >/dev/null 2>&1

(
    for _ in 1 2 3 4 5 6 7 8; do
        sleep 1
        pgrep -x "mako|swaync|dunst" >/dev/null || continue
        systemctl --user stop mako.service swaync.service dunst.service >/dev/null 2>&1
        pkill -x "mako|swaync|dunst"
    done
) >/dev/null 2>&1 </dev/null &
disown
