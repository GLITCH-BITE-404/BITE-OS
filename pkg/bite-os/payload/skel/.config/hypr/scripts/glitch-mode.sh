#!/usr/bin/env bash
set -u
unset HL_INITIAL_WORKSPACE_TOKEN

[ -d /usr/lib/bite-os/compat ] && PATH="/usr/lib/bite-os/compat:$PATH"
RUN="${XDG_RUNTIME_DIR:-/tmp}/bite-hacker"
HACK="$HOME/.config/glitch/hacker"
WALL="$HOME/.config/hypr/wallpapers/dedsec.mp4"
SHOWN="${XDG_STATE_HOME:-$HOME/.local/state}/caelestia/wallpaper/path.txt"

hypr() { hyprctl dispatch "$@" >/dev/null 2>&1; }
shell() { qs -c caelestia ipc call biteStyle "$1" >/dev/null 2>&1; }

is_video() { case "${1##*.}" in mp4 | webm | mkv | mov | avi | gif) return 0 ;; esac; return 1; }

play() {
    local tries
    for ((tries = 0; tries < 30; tries++)); do
        [ -d "$RUN" ] || return 0
        mpvpaper -o "--hwdec=vaapi --vo=dmabuf-wayland --no-audio --loop --no-osc --no-osd-bar --no-input-default-bindings --no-input-cursor --profile=fast --vd-lavc-threads=1 --cache=no --demuxer-readahead-secs=2" "$1" "$WALL" >/dev/null 2>&1 &
        echo $! > "$RUN/video"
        wait $!
        sleep 0.4
    done
}

wallpaper() {
    [ -f "$WALL" ] || return 0
    local before screen
    before="$(cat "$SHOWN" 2>/dev/null)"
    printf '%s\n' "$before" > "$RUN/wallpaper"
    screen="$(hyprctl monitors -j | jq -r '.[]|select(.focused).name')"
    if is_video "$before"; then
        pkill -CONT -x mpvpaper
        pkill -TERM -x mpvpaper
    fi
    play "$screen" &
    printf '%s\n' "$WALL" > "$SHOWN"
}

wallpaper_back() {
    [ -f "$1" ] || return 0
    [ "$(cat "$SHOWN" 2>/dev/null)" = "$WALL" ] || return 0
    if is_video "$1"; then
        ~/.config/hypr/scripts/wallpaper.sh restore >/dev/null 2>&1
    else
        printf '%s\n' "$1" > "$SHOWN"
    fi
}

window() {
    local class="$1" font="$2"
    shift 2
    [ -d "$RUN" ] || return 0
    foot -D "$HOME" -a "$class" -o pad=14x14 -o "colors-dark.alpha=${ALPHA:-0.85}" -f "JetBrainsMono Nerd Font:size=$font" "$@" >/dev/null 2>&1 &
    echo "$class $!" >> "$RUN/windows"
}

popup() {
    local act="$1" slot="$2" kind=pop
    [ "$act" = skull ] && kind=skull
    ALPHA=0.96 BITE_POP=1 BITE_LAUGHS=$((RANDOM % 14 + 26)) window "bite-$kind-$slot" "$([ $kind = skull ] && echo 8 || echo 9)" -e bash "$HACK/acts.sh" "$act"
}

show() {
    local acts=(breach crack profile exfil trace worm skull) act last= spot=0 slot id pid mode ids
    echo "$BASHPID" > "$RUN/show"
    sleep 3
    while [ -d "$RUN" ]; do
        if [ -f "$RUN/laugh" ]; then
            rm -f "$RUN/laugh"
            for slot in $(shuf -i 1-5 -n $((RANDOM % 3 + 2))); do
                popup skull "$slot"
                sleep 0.22
            done
            sleep 5
            continue
        fi
        mode="$(jq -r '.hackShow // "popups"' "$HOME/.config/caelestia/bite-style.json" 2>/dev/null)"
        if [ "$mode" = off ] || [ "$(hyprctl activeworkspace -j | jq -r .id)" != "$(cat "$RUN/own")" ]; then
            sleep 2
            continue
        fi
        act="${acts[RANDOM % ${#acts[@]}]}"
        [ "$act" = "$last" ] && continue
        last="$act"
        if [ "$mode" = terminals ]; then
            ids=()
            for id in top wave log; do
                pid="$(cat "$RUN/pid-$id" 2>/dev/null)" && [ -d "/proc/$pid" ] && ids+=("$id")
            done
            if ((${#ids[@]})); then
                id="${ids[RANDOM % ${#ids[@]}]}"
                echo "$act" > "$RUN/act-$id"
                kill "$(cat "$RUN/pid-$id")" 2>/dev/null
            fi
            sleep $((RANDOM % 4 + 6))
        else
            spot=$((spot % 5 + RANDOM % 2 + 1))
            ((spot > 5)) && spot=1
            popup "$act" "$spot"
            for ((slot = RANDOM % 6 + 5; slot > 0; slot--)); do
                [ -f "$RUN/laugh" ] && break
                sleep 0.5
            done
        fi
    done
}

reveal() {
    mkdir "$RUN/revealed" 2>/dev/null || return 0
    kill "$(cat "$RUN/tty" 2>/dev/null)" 2>/dev/null
    sleep 0.75
    [ -d "$RUN" ] || return 0
    hypr workspace "$(cat "$RUN/own")"
    local font=9 music="$HOME/.config/cava/config"
    [ "$(hyprctl monitors -j | jq -r '.[]|select(.focused)|.width/.scale|floor')" -lt 1800 ] && font=6
    { grep -v '^ *framerate' "$music" 2>/dev/null; printf '\n[general]\nframerate = 30\n'; } > "$RUN/cava"
    window bite-term-shell "$font" -e "${SHELL:-bash}" -ic 'bash ~/.config/glitch/bin/glitch-fetch.sh; exec $SHELL'
    sleep 0.3
    window bite-term-top "$font" -e bash "$HACK/pane.sh" top btop
    sleep 0.3
    window bite-term-wave "$font" -e bash "$HACK/pane.sh" wave cava -p "$RUN/cava"
    sleep 0.3
    window bite-term-log "$font" -e bash "$HACK/pane.sh" log journalctl -f -n 60 -o cat --grep '^(?!.*(([0-9a-f]{2}:){5}|([0-9]+[.]){3}[0-9]+|UFW)).'
    show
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
    sleep 0.6
    [ -d "$RUN" ] && wallpaper
    wait "$pid"
    [ -d "$RUN" ] && reveal
}

stop() {
    local class pid back wall
    kill "$(cat "$RUN/show" 2>/dev/null)" 2>/dev/null
    kill "$(cat "$RUN/tty" 2>/dev/null)" 2>/dev/null
    back="$(cat "$RUN/workspace" 2>/dev/null)"
    wall="$(cat "$RUN/wallpaper" 2>/dev/null)"
    while read -r class pid; do
        grep -qa -- "$class" "/proc/$pid/cmdline" 2>/dev/null || continue
        [ "$class" = bite-term-shell ] && pgrep -P "$(pgrep -P "$pid" | head -1)" >/dev/null 2>&1 && continue
        kill "$pid"
    done < <(cat "$RUN/windows" 2>/dev/null)
    pid="$(cat "$RUN/video" 2>/dev/null)"
    grep -qa mpvpaper "/proc/${pid:-0}/cmdline" 2>/dev/null && kill -CONT "$pid" && kill "$pid"
    rm -rf "$RUN"
    shell hackOff
    [ -n "$back" ] && hypr workspace "$back"
    wallpaper_back "$wall"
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
