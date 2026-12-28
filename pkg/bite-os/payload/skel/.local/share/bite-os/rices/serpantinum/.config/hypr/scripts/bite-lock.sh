#!/usr/bin/env bash

set -u
QS_BIN="quickshell"

shell_alive() {
    pgrep -x "$QS_BIN" >/dev/null 2>&1 || return 1
    local qml="${MAIN_QML:-$HOME/.local/share/serpantinum/src/quickshell/Shell.qml}"
    timeout 2 "$QS_BIN" -p "$qml" ipc show >/dev/null 2>&1
}

lock_via_shell()   { timeout 3 serpantinum lock >/dev/null 2>&1; }
lock_via_hyprlock() { command -v hyprlock >/dev/null 2>&1 || return 1
                      [ -f "$HOME/.config/hypr/hyprlock.conf" ] || return 1
                      hyprlock >/dev/null 2>&1 & sleep 0.5; pgrep -x hyprlock >/dev/null; }
lock_via_swaylock() { command -v swaylock >/dev/null 2>&1 || return 1
                      swaylock -f -c 0b0b0fee >/dev/null 2>&1; sleep 0.5
                      pgrep -x swaylock >/dev/null; }
lock_via_qml()      { local qml="$HOME/.config/hypr/scripts/quickshell/Lock.qml"
                      [ -f "$qml" ] || return 1
                      setsid -f "$QS_BIN" -p "$qml" >/dev/null 2>&1; sleep 1
                      pgrep -f "$QS_BIN -p $qml" >/dev/null; }

really_locked() {
    for _ in {1..15}; do
        [ "$(hyprctl locked 2>/dev/null)" = false ] || return 0
        sleep 0.2
    done
    return 1
}

fallback_running() {
    pgrep -x 'hyprlock|swaylock' >/dev/null || pgrep -f "$QS_BIN -p .*scripts/quickshell/Lock\.qml" >/dev/null
}

fallback_running && exit 0

if shell_alive && lock_via_shell && really_locked; then
    exit 0
fi

hyprctl notify -1 3000 "rgb(ffaa00)" "◈ shell lock unavailable — fallback locker" >/dev/null 2>&1

lock_via_qml && really_locked && exit 0
lock_via_hyprlock && exit 0
lock_via_swaylock && exit 0

hyprctl notify -1 6000 "rgb(ff5555)" "◈ LOCK FAILED — no locker available" >/dev/null 2>&1
exit 1
