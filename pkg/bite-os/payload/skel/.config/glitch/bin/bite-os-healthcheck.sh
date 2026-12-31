#!/usr/bin/env bash
set -uo pipefail

RICES="$HOME/.local/share/bite-os/rices"
HYPR="$HOME/.config/hypr"
STATE_DIR="$HOME/.local/state/bite-os"
LOG="$STATE_DIR/healthcheck.log"
mkdir -p "$STATE_DIR"

log() { printf '[%s] %s\n' "$(date '+%F %T')" "$*" >> "$LOG"; }
binds() { local n; n="$(grep -c '^\s*bind' "$1" 2>/dev/null)"; echo "${n:-0}"; }
healthy() { [ -s "$1/hyprland.conf" ] && [ "$(binds "$1/config/keybindings.conf")" -ge 5 ]; }

: > "$LOG"
log "health check"

ACTIVE="$(cat "$RICES/.active" 2>/dev/null)"
[ -n "$ACTIVE" ] || ACTIVE="$(cat "$STATE_DIR/active-shell" 2>/dev/null)"
case "$ACTIVE" in
    caelestia|serpantinum) log "active rice: $ACTIVE" ;;
    *) log "active rice unknown (${ACTIVE:-none}), skipping"; exit 0 ;;
esac

vault_ok=0
healthy "$RICES/$ACTIVE/.config/hypr" && vault_ok=1
log "vault copy: $([ "$vault_ok" -eq 1 ] && echo ok || echo broken)"

if healthy "$HYPR"; then
    log "live config ok"
    exit 0
fi

log "live config broken ($(binds "$HYPR/config/keybindings.conf") binds), recompiling"
[ -x "$HYPR/scripts/settings_watcher.sh" ] && bash "$HYPR/scripts/settings_watcher.sh" --compile >> "$LOG" 2>&1

if ! healthy "$HYPR" && [ "$vault_ok" -eq 1 ]; then
    log "still broken, loading $ACTIVE from the vault"
    SWITCH="$HOME/.config/glitch/bin/dots-switch.sh"
    if hyprctl dispatch exec "env DOTS_FROM_VAULT=1 DOTS_REPAIR=1 $SWITCH $ACTIVE" 2>> "$LOG" | grep -qx ok; then
        for _ in $(seq 60); do healthy "$HYPR" && break; sleep 0.5; done
        healthy "$HYPR" && { log "repaired, starting $ACTIVE"; exit 0; }
    else
        "$HOME/.config/glitch/bin/rice" load "$ACTIVE" >> "$LOG" 2>&1
    fi
fi
healthy "$HYPR" && hyprctl reload >> "$LOG" 2>&1

if healthy "$HYPR"; then
    log "repaired"
    notify-send -a "BITE-OS" "Config repaired" "Your config was broken and got restored." 2>/dev/null || true
else
    log "repair failed"
    notify-send -a "BITE-OS" -u critical "Config repair failed" \
        "Press Super+Esc to switch desktops, or run 'rice rollback' from a TTY." 2>/dev/null || true
fi
exit 0
