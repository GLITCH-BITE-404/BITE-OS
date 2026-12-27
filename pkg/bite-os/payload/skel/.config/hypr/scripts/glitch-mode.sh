#!/usr/bin/env bash
set -u
unset HL_INITIAL_WORKSPACE_TOKEN

[ -d /usr/lib/bite-os/compat ] && PATH="/usr/lib/bite-os/compat:$PATH"
RUN="${XDG_RUNTIME_DIR:-/tmp}/bite-hacker"
HACK="$HOME/.config/glitch/hacker"
WALL="$HOME/.config/hypr/wallpapers/dedsec.mp4"
SAVED="${XDG_STATE_HOME:-$HOME/.local/state}/hypr/wallpaper"

hypr() { hyprctl dispatch "$@" >/dev/null 2>&1; }
shell() { qs -c caelestia ipc call biteStyle "$1" >/dev/null 2>&1; }

wallpaper() {
    [ -f "$WALL" ] || return 0
    local before
    before="$(cat "$SAVED" 2>/dev/null)"
    ~/.config/hypr/scripts/wallpaper.sh "$WALL" >/dev/null 2>&1
    if [ -n "$before" ]; then printf '%s\n' "$before" > "$SAVED"; else rm -f "$SAVED"; fi
}

term() {
    local id="$1" font=9
    shift
    [ "$(hyprctl monitors -j | jq -r '.[]|select(.focused)|.width/.scale|floor')" -lt 1800 ] && font=6
    foot -D "$HOME" -a "bite-term-$id" -o pad=14x14 -o colors-dark.alpha=0.6 -f "JetBrainsMono Nerd Font:size=$font" "$@" >/dev/null 2>&1 &
    echo "$id $!" >> "$RUN/terms"
    disown
}

reveal() {
    mkdir "$RUN/revealed" 2>/dev/null || return 0
    kill "$(cat "$RUN/tty" 2>/dev/null)" 2>/dev/null
    sleep 0.75
    [ -d "$RUN" ] || return 0
    hypr workspace "$(cat "$RUN/own")"
    term shell -e "${SHELL:-bash}" -ic 'bash ~/.config/glitch/bin/glitch-fetch.sh; exec $SHELL'
    sleep 0.3
    term top -e btop
    sleep 0.3
    term wave -e cava
    sleep 0.3
    term log -e sh -c 'SYSTEMD_COLORS=16 journalctl -f -n 80 -o cat | grep --line-buffered -vE "([0-9a-fA-F]{2}:){5}|[0-9]+[.][0-9]+[.][0-9]+[.][0-9]+"'
}

start() {
    mkdir "$RUN" 2>/dev/null || exit 0
    hyprctl activeworkspace -j | jq -r .id > "$RUN/workspace"
    local free
    free="$(hyprctl workspaces -j | jq '[.[].id] as $used | [range(1; 100)] - $used | .[0]')"
    hypr workspace "$free"
    echo "$free" > "$RUN/own"
    shell hackCover
    local size=16
    [ "$(hyprctl monitors -j | jq -r '.[]|select(.focused)|if .scale < 1.5 then .height else 0 end')" -ge 2160 ] && size=32
    FONTCONFIG_FILE="$HACK/fonts.conf" foot -c "$HACK/tty.ini" -o "font=Bite Console:pixelsize=$size" -a bite-tty -e bash "$HACK/tty.sh" >/dev/null 2>&1 &
    local pid=$!
    echo "$pid" > "$RUN/tty"
    sleep 1
    [ -d "$RUN" ] && wallpaper
    wait "$pid"
    [ -d "$RUN" ] && reveal
}

stop() {
    local id pid
    kill "$(cat "$RUN/tty" 2>/dev/null)" 2>/dev/null
    while read -r id pid; do
        [ "$id" = shell ] && pgrep -P "$(pgrep -P "$pid" | head -1)" >/dev/null 2>&1 && continue
        grep -qa "bite-term-$id" "/proc/$pid/cmdline" 2>/dev/null && kill "$pid"
    done < <(cat "$RUN/terms" 2>/dev/null)
    local back
    back="$(cat "$RUN/workspace" 2>/dev/null)"
    rm -rf "$RUN"
    shell hackOff
    [ -n "$back" ] && hypr workspace "$back"
    ~/.config/hypr/scripts/wallpaper.sh restore >/dev/null 2>&1
}

case "${1:-toggle}" in
    toggle) if [ -d "$RUN" ]; then stop; else start; fi ;;
    bite)
        [ -d "$RUN" ] || exit 0
        shell hackBite
        sleep 1.6
        [ -d "$RUN" ] && reveal
        ;;
    reveal) [ -d "$RUN" ] && reveal ;;
esac
