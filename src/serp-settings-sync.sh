#!/usr/bin/env bash

SRC_CFG="$HOME/.config/serpantinum"
SRC_STATE="$HOME/.local/state/serpantinum"
VAULT="$HOME/.local/share/bite-os/rices/_last/serpantinum"
ACTIVE_FILE="$HOME/.local/share/bite-os/rices/.active"
CACHE_DIR="$HOME/.cache/serp-settings-sync"
mkdir -p "$CACHE_DIR"

LOCK="$CACHE_DIR/sync.pid"
_take_lock() { ( set -o noclobber; echo $$ > "$LOCK" ) 2>/dev/null; }
if ! _take_lock; then
    _holder="$(cat "$LOCK" 2>/dev/null)"
    if [ -n "$_holder" ] && kill -0 "$_holder" 2>/dev/null; then exit 0; fi
    rm -f "$LOCK"; _take_lock || exit 0
fi
cleanup() { rm -f "$LOCK"; [ -n "${CFG_WATCH:-}" ] && kill "$CFG_WATCH" 2>/dev/null; [ -n "${COL_WATCH:-}" ] && kill "$COL_WATCH" 2>/dev/null; }
trap 'cleanup' EXIT
trap 'cleanup; exit 0' INT TERM HUP

active_is_serpantinum() {
    [ "$(cat "$ACTIVE_FILE" 2>/dev/null)" = "serpantinum" ]
}

sync_settings() {
    local src="$SRC_CFG/settings.json" dst="$VAULT/.config/serpantinum/settings.json"
    [ -f "$src" ] || return 0
    jq -e . "$src" >/dev/null 2>&1 || return 0
    cmp -s "$src" "$dst" && return 0
    mkdir -p "$(dirname "$dst")"
    cp -a "$src" "$dst.tmp" && mv -f "$dst.tmp" "$dst"
}

WIDGET_HIST="$HOME/.local/share/bite-os/rices/_widget-history/serpantinum"
backup_if_shrunk() {
    local new="$1" old="$2" rel="$3" n o
    [ -f "$old" ] || return 0
    n="$(jq 'if type=="array" then length else 0 end' "$new" 2>/dev/null)" || return 0
    o="$(jq 'if type=="array" then length else 0 end' "$old" 2>/dev/null)" || return 0
    [[ "$n" =~ ^[0-9]+$ && "$o" =~ ^[0-9]+$ ]] || return 0
    [ "$n" -lt "$o" ] || return 0
    mkdir -p "$WIDGET_HIST"
    cp -a "$old" "$WIDGET_HIST/${rel//\//_}-$(date +%Y%m%d-%H%M%S)-${o}widgets.json"
    ls -1t "$WIDGET_HIST"/*.json 2>/dev/null | tail -n +31 | xargs -r rm -f
}

sync_widgets() {
    local src="$SRC_STATE/widgets" dst="$VAULT/.local/state/serpantinum/widgets"
    [ -d "$src" ] || return 0
    while IFS= read -r f; do
        [ -f "$f" ] || continue
        jq -e . "$f" >/dev/null 2>&1 || continue
        local rel="${f#$src/}"
        local out="$dst/$rel"
        cmp -s "$f" "$out" && continue
        backup_if_shrunk "$f" "$out" "$rel"
        [ -x "$HOME/.config/hypr/scripts/widget-journal.sh" ] && \
            "$HOME/.config/hypr/scripts/widget-journal.sh" record "$out" "$f" "${rel%%/*}"
        [ -x "$HOME/.config/hypr/scripts/widget-saves.sh" ] && \
            "$HOME/.config/hypr/scripts/widget-saves.sh" auto-tick
        mkdir -p "$(dirname "$out")"
        cp -a "$f" "$out.tmp" && mv -f "$out.tmp" "$out"
    done < <(find "$src" -type f -name '*.json' 2>/dev/null)
}

sync_all() { active_is_serpantinum || return 0; [ -f "$VAULT/manifest.txt" ] || return 0; sync_settings; sync_widgets; }

sync_all
command -v inotifywait >/dev/null || exit 0
inotifywait -m -q -e close_write,moved_to --format '%w%f' \
    "$SRC_CFG" 2>/dev/null | while read -r _; do sync_all; done &
CFG_WATCH=$!
mkdir -p "$SRC_STATE"
inotifywait -m -q -e close_write,moved_to --format '%f' "$SRC_STATE" 2>/dev/null \
    | while read -r f; do
        [ "$f" = qs_colors.json ] && active_is_serpantinum \
            && "$HOME/.config/glitch/bin/term-colors" apply >/dev/null 2>&1
      done &
COL_WATCH=$!
mkdir -p "$SRC_STATE/widgets"
inotifywait -m -q -r -e close_write,moved_to,create --format '%w%f' \
    "$SRC_STATE/widgets" 2>/dev/null | while read -r _; do sync_all; done
