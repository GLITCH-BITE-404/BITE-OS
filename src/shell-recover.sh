#!/usr/bin/env bash

set -u

QS_BIN="quickshell"
RUN="${XDG_RUNTIME_DIR:-/tmp}"
PIDFILE="$RUN/serpantinumd.pid"
LOCKFILE="$RUN/serpantinumd.lock"

note() { hyprctl notify -1 4000 "rgb(88ccff)" "◈ shell-recover: $*" >/dev/null 2>&1; }
fail() { hyprctl notify -1 6000 "rgb(ff5555)" "◈ shell-recover: $*" >/dev/null 2>&1; }

resolve_qml() {
    local d
    for d in "$HOME/.local/share/serpantinum/src" "${SERPANTINUM_DIR:-}"; do
        [ -n "$d" ] && [ -f "$d/quickshell/Shell.qml" ] && { echo "$d/quickshell/Shell.qml"; return 0; }
    done
    local p; p="$(pgrep -x "$QS_BIN" | head -1)"
    if [ -n "$p" ]; then
        tr '\0' '\n' < "/proc/$p/cmdline" 2>/dev/null | grep -m1 'Shell\.qml$' && return 0
    fi
    return 1
}

stop_shell() {
    local qml="$1" pid=""
    [ -f "$PIDFILE" ] && pid="$(cat "$PIDFILE" 2>/dev/null)"

    pkill -TERM -f "focus_daemon.py"           2>/dev/null
    [ -n "$qml" ] && pkill -TERM -f "${QS_BIN}.*${qml}" 2>/dev/null
    [ -n "$pid" ] && kill -TERM "$pid"         2>/dev/null

    local n=0
    while [ "$n" -lt 20 ]; do
        pgrep -x "$QS_BIN" >/dev/null 2>&1 || break
        sleep 0.1; n=$((n+1))
    done

    pkill -KILL -f "focus_daemon.py"           2>/dev/null
    [ -n "$qml" ] && pkill -KILL -f "${QS_BIN}.*${qml}" 2>/dev/null
    pkill -KILL -f "serpantinumd"              2>/dev/null

    pkill -KILL -f "serpantinum/src/quickshell/\.\./scripts/"     2>/dev/null
    pkill -KILL -f "serpantinum/src/quickshell/watchers/"        2>/dev/null
    pkill -KILL -f "inotifywait.*serpantinum"                    2>/dev/null
    pkill -KILL -f "${QS_BIN} -p .*Runner\.qml"                 2>/dev/null

    rm -f "$PIDFILE" "$LOCKFILE" /tmp/serpantinumd.pid /tmp/serpantinumd.lock 2>/dev/null
}

start_shell() {
    local d
    for d in "$HOME/.local/bin/serpantinumd" "$HOME/.local/share/serpantinum/bin/serpantinumd"; do
        [ -x "$d" ] || continue
        setsid "$d" start >/dev/null 2>&1 < /dev/null &
        return 0
    done
    local qml="$1"
    [ -n "$qml" ] || return 1
    setsid "$QS_BIN" -p "$qml" >/dev/null 2>&1 < /dev/null &
}

QML="$(resolve_qml || true)"

case "${1:-restart}" in
    stop)
        stop_shell "$QML"; note "stopped"
        ;;
    start)
        start_shell "$QML" && note "started" || fail "could not start"
        ;;
    restart|*)
        note "restarting…"
        stop_shell "$QML"
        sleep 0.3
        if start_shell "$QML"; then
            n=0
            while [ "$n" -lt 50 ]; do
                pgrep -x "$QS_BIN" >/dev/null 2>&1 && { note "back up"; exit 0; }
                sleep 0.1; n=$((n+1))
            done
            fail "did not come back — run 'serpantinumd -v start' in a terminal"
            exit 1
        else
            fail "could not start"; exit 1
        fi
        ;;
esac
