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

setting() { jq -r --arg k "$1" --arg d "$2" '.[$k] // $d' "$HOME/.config/caelestia/bite-style.json" 2>/dev/null || echo "$2"; }

accent() {
    case "$1" in
        yellow) echo ffd400 ;; red) echo ff2a3c ;; green) echo 2bff6a ;;
        blue) echo 22c8ff ;; pink) echo ff2f92 ;; white) echo f4f4f4 ;;
    esac
}

color_of() {
    local want ring=(yellow pink blue green red)
    want="$(setting hackColor yellow)"
    if [ "$want" = mix ]; then
        case "$1" in *shell) want=yellow ;; *top) want=pink ;; *wave) want=blue ;; *log) want=green ;; bite-p* | bite-s*) want="${ring[${1##*-} - 1]}" ;; esac
    fi
    echo "$want"
}

shade() {
    local i from="$1" to="$2" part="$3" x y
    for i in 0 2 4; do
        x=$((16#${from:i:2})) y=$((16#${to:i:2}))
        printf '%02x' $((x + (y - x) * part / 100))
    done
}

palette() {
    local c="$1" dark light
    dark="$(shade 000000 "$c" 5)" light=ffffff
    printf '%s\n' "background=$dark" "foreground=$(shade "$c" $light 12)" "cursor=$dark $c" \
        "regular0=$(shade 000000 "$c" 14)" "regular1=$c" "regular2=$(shade 000000 "$c" 78)" "regular3=$(shade "$c" $light 25)" \
        "regular4=$(shade 000000 "$c" 66)" "regular5=$(shade 000000 "$c" 86)" "regular6=$(shade "$c" $light 15)" "regular7=$(shade "$c" $light 35)" \
        "bright0=$(shade 000000 "$c" 50)" "bright1=$c" "bright2=$(shade 000000 "$c" 88)" "bright3=$(shade "$c" $light 40)" \
        "bright4=$(shade 000000 "$c" 76)" "bright5=$(shade 000000 "$c" 94)" "bright6=$(shade "$c" $light 25)" "bright7=$(shade "$c" $light 70)"
}

borders() {
    local class c key
    key="$(setting hackColor yellow)"
    [ "$(cat "$RUN/../bite-hacker-borders" 2>/dev/null)" = "$key" ] && return
    for class in bite-term-{shell,top,wave,log} bite-{pop,skull}-{1..5}; do
        c="$(accent "$(color_of "$class")")"
        [ -n "$c" ] && hyprctl keyword windowrule "border_color rgb($c) rgb($(shade 000000 "$c" 45)), match:class $class" >/dev/null 2>&1
    done
    echo "$key" > "$RUN/../bite-hacker-borders"
}

cursor_on() {
    local look theme size name
    look="$(setting hackCursor match)"
    [ "$look" = off ] && return
    theme="$(gsettings get org.gnome.desktop.interface cursor-theme 2>/dev/null | tr -d "'")"
    size="$(gsettings get org.gnome.desktop.interface cursor-size 2>/dev/null)"
    case "$theme" in '' | bite-hacker-*) theme="${XCURSOR_THEME:-Bibata-Modern-Classic}" ;; esac
    [ "${size:-0}" -gt 0 ] 2>/dev/null || size="${XCURSOR_SIZE:-24}"
    if [ "$look" = match ]; then
        look="$(setting hackColor yellow)"
        [ "$look" = mix ] && look=cycle
        [ "$look" = theme ] && return
    fi
    name="$("$HACK/cursor.py" "$look" "$theme" "$size")" || return
    [ -d "$RUN" ] || return
    printf '%s\n%s\n' "$theme" "$size" > "$RUN/cursor"
    until [ -d "$RUN/revealed" ]; do
        [ -d "$RUN" ] || return
        sleep 0.1
    done
    hyprctl setcursor "$name" "$size" >/dev/null 2>&1
}

btop_theme() {
    local c="$1" low mid
    low="$(shade 000000 "$c" 45)" mid="$(shade 000000 "$c" 75)"
    mkdir -p "$RUN/themes"
    {
        echo 'theme[main_bg]=""'
        for k in main_fg title hi_fg proc_misc; do echo "theme[$k]=\"#$c\""; done
        echo "theme[selected_bg]=\"#$c\""
        echo 'theme[selected_fg]="#000000"'
        for k in inactive_fg div_line cpu_box mem_box net_box proc_box meter_bg; do echo "theme[$k]=\"#$low\""; done
        for k in temp cpu free cached available used download upload process; do
            echo "theme[${k}_start]=\"#$low\""; echo "theme[${k}_mid]=\"#$mid\""; echo "theme[${k}_end]=\"#$c\""
        done
    } > "$RUN/themes/bite.theme"
    { grep -vE '^(color_theme|theme_background)' "$HOME/.config/btop/btop.conf" 2>/dev/null; printf 'color_theme = "%s"\ntheme_background = False\n' bite; } > "$RUN/btop.conf"
}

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
    local class="$1" font="$2" c line look=() alpha=0.8
    shift 2
    [ -d "$RUN" ] || return 0
    c="$(accent "$(color_of "$class")")"
    if [ -n "$c" ]; then
        while IFS= read -r line; do look+=(-o "colors-dark.$line"); done < <(palette "$c")
    fi
    case "$(setting hackGlass bit)" in solid) alpha=1.0 ;; lot) alpha=0.55 ;; esac
    [[ "$class" == bite-term-* || "$alpha" == 1.0 ]] || alpha=0.92
    BITE_KEEP_COLORS="$c" foot -D "$HOME" -a "$class" -o pad=14x14 "${look[@]}" -o "colors-dark.alpha=$alpha" -f "JetBrainsMono Nerd Font:size=$font" "$@" >/dev/null 2>&1 &
    echo "$class $!" >> "$RUN/windows"
}

popup() {
    local act="$1" slot="$2" kind=pop font=9
    [ "$act" = anim ] && kind=skull font=8
    BITE_ANIM="$(setting hackAnim random)" BITE_POP=1 window "bite-$kind-$slot" "$font" -e bash "$HACK/acts.sh" "$act"
}

busy() { hyprctl clients -j | jq '[.[]|select(.class|test("^bite-(pop|skull)"))]|length'; }

show() {
    local acts=(breach crack profile exfil trace worm anim anim) act last= spot=0 slot id pid mode ids wait
    echo "$BASHPID" > "$RUN/show"
    sleep 3
    while [ -d "$RUN" ]; do
        if [ -f "$RUN/laugh" ]; then
            rm -f "$RUN/laugh"
            for slot in $(shuf -i 1-5 -n $((RANDOM % 3 + 2))); do
                popup anim "$slot"
                sleep 0.22
            done
            sleep 5
            continue
        fi
        mode="$(setting hackShow popups)"
        case "$(setting hackPace normal)" in calm) wait=$((RANDOM % 14 + 20)) ;; crazy) wait=$((RANDOM % 2 + 1)) ;; *) wait=$((RANDOM % 6 + 5)) ;; esac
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
            sleep $((wait / 2 + 2))
        else
            spot=$((spot % 5 + RANDOM % 2 + 1))
            ((spot > 5)) && spot=1
            [ "$(busy)" -lt 7 ] && popup "$act" "$spot"
            for ((slot = wait; slot > 0; slot--)); do
                [ -f "$RUN/laugh" ] && break
                sleep 0.5
            done
        fi
    done
}

reveal() {
    mkdir "$RUN/revealed" 2>/dev/null || return 0
    kill "$(cat "$RUN/tty" 2>/dev/null)" 2>/dev/null
    hypr workspace "$(cat "$RUN/own")"
    sleep 0.75
    [ -d "$RUN" ] || return 0
    local font=9 c top=(btop)
    [ "$(hyprctl monitors -j | jq -r '.[]|select(.focused)|.width/.scale|floor')" -lt 1800 ] && font=6
    awk -v c="$(accent "$(color_of bite-term-wave)")" '
        /^ *\[/ { skip = (c != "" && $0 ~ /\[color\]/) }
        !skip && !/^ *framerate/
        END { print "\n[general]\nframerate = 30"; if (c != "") print "\n[color]\nforeground = \047#" c "\047" }' \
        <(cat "$HOME/.config/cava/config" 2>/dev/null) > "$RUN/cava"
    c="$(accent "$(color_of bite-term-top)")"
    [ -n "$c" ] && btop_theme "$c" && top=(btop -c "$RUN/btop.conf" --themes-dir "$RUN/themes")
    window bite-term-shell "$font" -e "${SHELL:-bash}" -ic 'bash ~/.config/glitch/bin/glitch-fetch.sh; exec $SHELL'
    sleep 0.3
    BITE_ANIM="$(setting hackAnim random)" window bite-term-top "$font" -e bash "$HACK/pane.sh" top "${top[@]}"
    sleep 0.3
    BITE_ANIM="$(setting hackAnim random)" window bite-term-wave "$font" -e bash "$HACK/pane.sh" wave cava -p "$RUN/cava"
    sleep 0.3
    BITE_ANIM="$(setting hackAnim random)" window bite-term-log "$font" -e bash "$HACK/pane.sh" log journalctl -f -n 60 -o cat --grep '^(?!.*(([0-9a-f]{2}:){5}|([0-9]+[.]){3}[0-9]+|UFW)).'
    show
}

start() {
    mkdir "$RUN" 2>/dev/null || exit 0
    hyprctl activeworkspace -j | jq -r .id > "$RUN/workspace"
    local free
    free="$(hyprctl workspaces -j | jq '[.[].id] as $used | [range(1; 100)] - $used | .[0]')"
    echo "$free" > "$RUN/own"
    borders
    cursor_on &
    if [ "$(setting hackIntro full)" = bite ]; then
        wallpaper
        shell hackBite
        sleep 1.6
        [ -d "$RUN" ] && reveal
        return
    fi
    hypr workspace "$free"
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
    local class pid back wall old
    kill "$(cat "$RUN/show" 2>/dev/null)" 2>/dev/null
    kill "$(cat "$RUN/tty" 2>/dev/null)" 2>/dev/null
    back="$(cat "$RUN/workspace" 2>/dev/null)"
    wall="$(cat "$RUN/wallpaper" 2>/dev/null)"
    [ -f "$RUN/cursor" ] && { mapfile -t old < "$RUN/cursor"; hyprctl setcursor "${old[0]}" "${old[1]}" >/dev/null 2>&1; }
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
