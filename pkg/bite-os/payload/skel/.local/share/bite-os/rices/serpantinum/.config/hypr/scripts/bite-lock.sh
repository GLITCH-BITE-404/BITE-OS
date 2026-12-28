#!/usr/bin/env bash

set -u
QS_BIN="quickshell"

exec 9>"${XDG_RUNTIME_DIR:-/tmp}/bite-lock.busy"
flock -n 9 || exit 0

shell_alive() {
    pgrep -x "$QS_BIN" >/dev/null 2>&1 || return 1
    local qml="${MAIN_QML:-$HOME/.local/share/serpantinum/src/quickshell/Shell.qml}"
    timeout 2 "$QS_BIN" -p "$qml" ipc show >/dev/null 2>&1
}

lock_via_shell()   { timeout 3 serpantinum lock >/dev/null 2>&1; }
lock_via_hyprlock() { command -v hyprlock >/dev/null 2>&1 || return 1
                      [ -f "$HOME/.config/hypr/hyprlock.conf" ] || return 1
                      hyprlock >/dev/null 2>&1 9>&- & sleep 0.5; pgrep -x hyprlock >/dev/null; }
lock_via_swaylock() { command -v swaylock >/dev/null 2>&1 || return 1
                      swaylock -f -c 0b0b0fee >/dev/null 2>&1 9>&-; sleep 0.5
                      pgrep -x swaylock >/dev/null; }
lock_via_qml() {
    local qml="$HOME/.config/hypr/scripts/quickshell/Lock.qml"
    [ -f "$qml" ] || return 1
    setsid -f "$QS_BIN" -p "$qml" >/dev/null 2>&1 9>&-
    really_locked || return 1
    setsid -f bash -c 'until [ "$(hyprctl locked 2>/dev/null)" = false ]; do sleep 1; done; pkill -f "$1"' _ "$LEFTOVER" >/dev/null 2>&1 9>&-
}

LEFTOVER="^$QS_BIN -p $HOME/.config/hypr/scripts/quickshell/Lock\\.qml"

really_locked() {
    for _ in {1..15}; do
        [ "$(hyprctl locked 2>/dev/null)" = true ] && return 0
        sleep 0.2
    done
    return 1
}

if pgrep -x 'hyprlock|swaylock' >/dev/null || pgrep -f "$LEFTOVER" >/dev/null; then
    [ "$(hyprctl locked 2>/dev/null)" = false ] || exit 0
    pkill -f "$LEFTOVER"
fi

if shell_alive && lock_via_shell && really_locked; then
    exit 0
fi

lock_via_qml && exit 0
lock_via_hyprlock && exit 0
lock_via_swaylock && exit 0

hyprctl notify -1 6000 "rgb(ff5555)" "◈ LOCK FAILED — no locker available" >/dev/null 2>&1
exit 1
