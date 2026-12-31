#!/bin/bash

set -uo pipefail
APP="BITE-OS"
STATE_DIR="${HOME}/.local/state/bite-os"
mkdir -p "$STATE_DIR"
ACTIVE_SHELL_FILE="${STATE_DIR}/active-shell"     # caelestia | serpantinum
WATCHDOG_PID_FILE="${STATE_DIR}/watchdog.pid"
WATCHDOG_TIMEOUT=30
LOG="/tmp/dots-switch.log"

log() { printf '[%s] %s\n' "$(date +%H:%M:%S)" "$*" >> "$LOG"; }

notify() {
    busctl --user status org.freedesktop.Notifications >/dev/null 2>&1 || return 0
    notify-send -a "$APP" -i "applications-graphics" "$1" "$2" 2>/dev/null || true
}
free_notifications() {
    systemctl --user stop mako.service swaync.service dunst.service >/dev/null 2>&1
    pkill -x mako 2>/dev/null
    pkill -x swaync 2>/dev/null
    pkill -x dunst 2>/dev/null
    return 0
}

SWAP_LOCK="${STATE_DIR}/dots-switch.lock"
take_lock() { ( set -o noclobber; echo $$ > "$SWAP_LOCK" ) 2>/dev/null; }
if [[ -n "${DOTS_LOCK_OWNER:-}" ]] && [[ "${DOTS_LOCK_OWNER}" == "$(cat "$SWAP_LOCK" 2>/dev/null)" ]]; then
    log "re-entering under lock owned by $DOTS_LOCK_OWNER"
elif ! take_lock; then
    holder="$(cat "$SWAP_LOCK" 2>/dev/null)"
    if [[ -n "$holder" ]] && kill -0 "$holder" 2>/dev/null; then
        log "swap already in progress (pid $holder) — press ignored"
        notify "Swap in progress" "Hold up — already switching rices."
        exit 0
    fi
    log "stale swap lock from dead pid ${holder:-?} — reclaiming"
    rm -f "$SWAP_LOCK"
    take_lock || exit 0
fi
trap 'rm -f "$SWAP_LOCK"' EXIT

launch_caelestia_shell() {
    if [[ -x "$HOME/.config/hypr/scripts/launch_qs.sh" ]]; then
        "$HOME/.config/hypr/scripts/launch_qs.sh"
    else
        nohup caelestia shell -d >/tmp/caelestia.log 2>&1 &
        disown
    fi
    if command -v wl-paste >/dev/null && command -v cliphist >/dev/null; then
        setsid -f bash -c 'wl-paste --type text  --watch cliphist store' </dev/null >/dev/null 2>&1
        setsid -f bash -c 'wl-paste --type image --watch cliphist store' </dev/null >/dev/null 2>&1
    fi
    [[ -f "$HOME/.config/hypr/hypridle.conf" ]] && command -v hypridle >/dev/null && \
        setsid -f hypridle </dev/null >/dev/null 2>&1
    for _h in mpvpaper-autopause.sh wallpaper-guard.sh; do
        [[ -x "$HOME/.config/hypr/scripts/$_h" ]] && \
            setsid -f "$HOME/.config/hypr/scripts/$_h" </dev/null >/dev/null 2>&1
    done
}
launch_serpantinum_shell() {
    local sbin="$HOME/.local/share/serpantinum/bin/serpantinumd"
    if [[ -x "$sbin" ]]; then
        nohup "$sbin" start >/tmp/serpantinum.log 2>&1 &
        disown
    fi
    [[ -f "$HOME/.config/hypr/hypridle.conf" ]] && command -v hypridle >/dev/null && \
        setsid -f hypridle </dev/null >/dev/null 2>&1
    command -v playerctld  >/dev/null && { setsid -f playerctld </dev/null >/dev/null 2>&1; }
    if command -v wl-paste >/dev/null && command -v cliphist >/dev/null; then
        setsid -f bash -c 'wl-paste --type text  --watch cliphist store' </dev/null >/dev/null 2>&1
        setsid -f bash -c 'wl-paste --type image --watch cliphist store' </dev/null >/dev/null 2>&1
    fi
    [[ -x "$HOME/.config/hypr/scripts/settings_watcher.sh" ]] && \
        setsid -f "$HOME/.config/hypr/scripts/settings_watcher.sh" </dev/null >/dev/null 2>&1
    [[ -x "$HOME/.config/hypr/scripts/update_notifier.sh"  ]] && \
        setsid -f "$HOME/.config/hypr/scripts/update_notifier.sh"  </dev/null >/dev/null 2>&1
    [[ -x "$HOME/.config/hypr/scripts/serp-settings-sync.sh" ]] && \
        setsid -f "$HOME/.config/hypr/scripts/serp-settings-sync.sh" </dev/null >/dev/null 2>&1
}

caelestia_alive() {
    pgrep -f "qs -c caelestia" >/dev/null
}
serpantinum_alive() {
    pgrep -f "share/serpantinum/src/quickshell" >/dev/null || pgrep -f "serpantinumd" >/dev/null
}

caelestia_ready() { hyprctl layers 2>/dev/null | grep -q "namespace: caelestia-"; }
serpantinum_ready() { hyprctl layers 2>/dev/null | grep -q "namespace: quickshell,"; }
shell_ready() {
    case "$1" in
        caelestia) caelestia_ready ;;
        serpantinum) serpantinum_ready ;;
        *) return 0 ;;
    esac
}

kill_any_shell() {
    pkill -x qs 2>/dev/null
    pkill -x quickshell 2>/dev/null
    pkill -f "caelestia shell" 2>/dev/null
    [[ -x "$HOME/.local/share/serpantinum/bin/serpantinum" ]] && \
        "$HOME/.local/share/serpantinum/bin/serpantinum" kill >/dev/null 2>&1
    pkill -f "serpantinumd" 2>/dev/null
    pkill -f "share/serpantinum/src/quickshell" 2>/dev/null
    pkill -f "share/serpantinum/src/scripts/" 2>/dev/null
    pkill -f "share/serpantinum/src/quickshell/watchers/" 2>/dev/null
    pkill -f "inotifywait.*serpantinum" 2>/dev/null
    pkill -f "run/user/.*/serpantinum" 2>/dev/null
    pkill -f "serp-settings-sync.sh" 2>/dev/null
    pkill -f "notify-send.*[Uu]pdate available" 2>/dev/null
    pkill -f "scripts/quickshell/Shell.qml" 2>/dev/null
    pkill -f "scripts/quickshell/Main.qml" 2>/dev/null
    pkill -f "scripts/quickshell/focustime/focus_daemon.py" 2>/dev/null
    pkill -f "scripts/settings_watcher.sh" 2>/dev/null
    pkill -f "scripts/volume_listener.sh"  2>/dev/null
    pkill -f "scripts/update_notifier.sh"  2>/dev/null
    pkill -f "scripts/quickshell/watchers/" 2>/dev/null
    pkill -f "inotifywait.*quickshell" 2>/dev/null
    pkill -x awww-daemon 2>/dev/null
    pkill -x hypridle    2>/dev/null
    pkill -x playerctld  2>/dev/null
    pkill -f "wl-paste --type text --watch cliphist"  2>/dev/null
    pkill -f "wl-paste --type image --watch cliphist" 2>/dev/null
    pkill -f "mpvpaper-autopause" 2>/dev/null
    pkill -f "wallpaper-guard"    2>/dev/null
    pkill -CONT -x mpvpaper 2>/dev/null
    pkill -TERM -x mpvpaper 2>/dev/null
    for _i in $(seq 1 10); do pgrep -x mpvpaper >/dev/null 2>&1 || break; sleep 0.1; done
    pkill -KILL -x mpvpaper  2>/dev/null
    pkill -TERM -x hyprpaper 2>/dev/null
    sleep 0.5
}

restart_wallpaper() {
    if [[ "${1:-}" == "serpantinum" ]]; then
        return 0
    fi
    if [[ -x "$HOME/.config/hypr/scripts/wallpaper.sh" ]]; then
        setsid -f "$HOME/.config/hypr/scripts/wallpaper.sh" restore </dev/null >/dev/null 2>&1
    elif [[ -x "$HOME/.config/hypr/scripts/wallpaper-restore.sh" ]]; then
        setsid -f "$HOME/.config/hypr/scripts/wallpaper-restore.sh" </dev/null >/dev/null 2>&1
    fi
}

spawn_watchdog() {
    local target="$1"
    if [[ -f "$WATCHDOG_PID_FILE" ]]; then
        kill "$(cat "$WATCHDOG_PID_FILE")" 2>/dev/null
        rm -f "$WATCHDOG_PID_FILE"
    fi
    (
        trap - EXIT   # inherited from the parent; must not delete a newer run's lock
        sleep 4    # give the shell a moment to actually start
        local check
        case "$target" in
            caelestia) check=caelestia_alive ;;
            serpantinum) check=serpantinum_alive ;;
            *) exit 0 ;;
        esac
        local elapsed=4
        while (( elapsed < WATCHDOG_TIMEOUT )); do
            if $check; then
                log "watchdog: $target shell is alive after ${elapsed}s, exiting"
                rm -f "$WATCHDOG_PID_FILE"
                exit 0
            fi
            sleep 2
            elapsed=$((elapsed + 2))
        done
        rm -f "$WATCHDOG_PID_FILE"
        local loaded_src
        loaded_src="$(awk -F'\t' -v n="$target" '$1==n{print $2}' "$HOME/.local/share/bite-os/rices/.loaded-from" 2>/dev/null)"
        if [[ "$loaded_src" != "vault" ]]; then
            local lastdir="$HOME/.local/share/bite-os/rices/_last/$target"
            if [[ "$loaded_src" == "last" && -d "$lastdir" ]]; then
                rm -rf "${lastdir}.crashed"; mv "$lastdir" "${lastdir}.crashed"
            fi
            log "watchdog: $target ($loaded_src) NOT alive after ${WATCHDOG_TIMEOUT}s, falling back to vault copy"
            notify "Dots swap failed" "$target did not start — loading its saved vault version"
            DOTS_FROM_VAULT=1 "$0" "$target"
        else
            log "watchdog: $target shell NOT alive after ${WATCHDOG_TIMEOUT}s, AUTO-REVERTING"
            notify "Dots swap failed" "$target shell did not start — reverting to caelestia"
            DOTS_RESCUE=1 "$0" caelestia
        fi
    ) &
    disown
    echo $! > "$WATCHDOG_PID_FILE"
    log "watchdog spawned with PID $! for target=$target"
}

swap_to() {
    local target="$1"
    log "=== swap to $target (rescue=${DOTS_RESCUE:-0}) ==="

    local RICE=~/.config/glitch/bin/rice

    if [[ "${DOTS_RESCUE:-0}" != "1" && "${DOTS_FROM_VAULT:-0}" != "1" ]]; then
        local leaving; leaving="$("$RICE" current 2>/dev/null)"
        if [[ -n "$leaving" && "$leaving" != "(none)" ]]; then
            log "step 0: stash $leaving -> _last"
            "$RICE" stash "$leaving" >>"$LOG" 2>&1 || log "stash $leaving failed (continuing)"
        fi
    fi

    local -a load_args=("$target")
    if [[ -n "${DOTS_SRC:-}" ]]; then
        load_args+=(--from "$DOTS_SRC")
    elif [[ "${DOTS_RESCUE:-0}" != "1" && "${DOTS_FROM_VAULT:-0}" != "1" ]]; then
        load_args+=(--last)
    fi

    log "step 1: rice load ${load_args[*]}"
    if ! "$RICE" load "${load_args[@]}" >>"$LOG" 2>&1; then
        log "FAIL: rice load $target failed"
        notify "Dots swap failed" "Could not load rice '$target'"
        return 1
    fi

    log "step 2: kill current shell + helpers"
    kill_any_shell

    log "step 3: submap reset + hyprctl reload (×2)"
    hyprctl dispatch submap reset >>"$LOG" 2>&1 || true
    hyprctl reload >>"$LOG" 2>&1 || log "hyprctl reload #1 non-zero (continuing)"
    sleep 0.3
    hyprctl reload >>"$LOG" 2>&1 || log "hyprctl reload #2 non-zero (continuing)"
    sleep 0.3

    log "step 4: launch ${target} shell"
    case "$target" in
        caelestia) launch_caelestia_shell ;;
        serpantinum) launch_serpantinum_shell ;;
    esac

    log "step 5: settle + restart wallpaper"
    sleep 0.8
    restart_wallpaper "$target"
    ~/.config/glitch/bin/term-colors apply >/dev/null 2>&1 || true

    local waited=0
    while (( waited < 150 )); do
        shell_ready "$target" && break
        sleep 0.1; waited=$((waited + 1))
    done
    if (( waited >= 150 )); then
        log "step 6: ${target} shell did NOT paint within 15s (watchdog will decide)"
    else
        log "step 6: ${target} shell painted after $((waited / 10))s"
    fi
    free_notifications
    sleep 2

    if [[ "$target" == "caelestia" ]]; then
        hyprctl dispatch global caelestia:launcherInterrupt >/dev/null 2>&1 || true
    fi

    echo "$target" > "$ACTIVE_SHELL_FILE"

    if [[ "${DOTS_RESCUE:-0}" != "1" ]]; then
        spawn_watchdog "$target"
    fi

    if [[ "${DOTS_REPAIR:-0}" == "1" ]]; then
        notify "Config repaired" "Your config was missing or broken, so your saved $target copy was restored."
    elif [[ "$target" == "serpantinum" ]]; then
        notify "Now in serpantinum rice" "ESCAPE BACK: Super+Escape or Super+Ctrl+D for caelestia."
    else
        notify "Now in caelestia rice" "Your personal rice is restored. Super+Escape to swap again."
    fi
    log "swap_to $target complete"
}

cmd="${1:-status}"
case "$cmd" in
    caelestia|serpantinum)
        swap_to "$cmd"
        ;;
    toggle)
        cur="$(cat "$ACTIVE_SHELL_FILE" 2>/dev/null || echo caelestia)"
        case "$cur" in
            serpantinum) swap_to caelestia   ;;
            *)           swap_to serpantinum ;;
        esac
        ;;
    status)
        printf 'active-shell: %s\n' "$(cat "$ACTIVE_SHELL_FILE" 2>/dev/null || echo '(none)')"
        printf 'active-rice : %s\n' "$(~/.config/glitch/bin/rice current)"
        printf 'caelestia alive: %s\n' "$(caelestia_alive && echo yes || echo no)"
        printf 'serpantinum alive: %s\n' "$(serpantinum_alive && echo yes || echo no)"
        printf 'watchdog: %s\n' "$([[ -f "$WATCHDOG_PID_FILE" ]] && cat "$WATCHDOG_PID_FILE" || echo '(none)')"
        ;;
    help|--help|-h|"")
        sed -n '2,20p' "$0" | sed 's/^# \?//'
        ;;
    *)
        echo "unknown: $cmd" >&2; exit 2 ;;
esac
