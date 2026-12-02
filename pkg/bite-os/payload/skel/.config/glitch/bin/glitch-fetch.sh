#!/usr/bin/env bash
set -euo pipefail

readonly GLITCH_ROOT="${XDG_CONFIG_HOME:-$HOME/.config}/glitch"
readonly ICON_DIR="$GLITCH_ROOT/icons"
readonly TEMPLATE_DIR="$GLITCH_ROOT/templates"
readonly STATE_DIR="${XDG_RUNTIME_DIR:-/tmp}"
readonly STATE_FILE="$STATE_DIR/glitch-fetch-${PPID}.icon"
readonly ASCII_LOGO="${XDG_CONFIG_HOME:-$HOME/.config}/fastfetch/bite-os.txt"

images_supported() {
    [[ -t 1 ]] || return 1
    case "${TERM:-}" in
        linux|dumb|'') return 1 ;;
    esac
    [[ -n ${KITTY_WINDOW_ID:-} || -n ${GHOSTTY_BIN_DIR:-} ]] && return 0
    case "${TERM:-}|${TERM_PROGRAM:-}" in
        *kitty*|*ghostty*|*wezterm*|*WezTerm*|*foot*|*konsole*|*iTerm*|*mlterm*)
            return 0 ;;
    esac
    [[ -t 0 ]] || return 1
    local old resp=''
    old=$(stty -g 2>/dev/null) || return 1
    stty raw -echo min 0 time 3 2>/dev/null
    printf '\033[c' > /dev/tty 2>/dev/null
    IFS= read -r -t 1 -d c resp < /dev/tty 2>/dev/null || true
    stty "$old" 2>/dev/null
    [[ $resp =~ (^|[?\;])4([\;]|$) ]]
}

classify_icon() {
    local base; base="${1##*/}"
    case "$base" in
        sq_*) printf 'centered'     ;;
        wd_*) printf 'side-by-side' ;;
        tl_*) printf 'vertical'     ;;
        *)    printf 'centered'     ;;  
    esac
}

pick_icon() {
    local -a pool=()
    shopt -s nullglob nocaseglob
    pool=( "$ICON_DIR"/*.png  "$ICON_DIR"/*.jpg  "$ICON_DIR"/*.jpeg \
           "$ICON_DIR"/*.gif  "$ICON_DIR"/*.webp "$ICON_DIR"/*.bmp )
    shopt -u nullglob nocaseglob
    (( ${#pool[@]} == 0 )) && { printf ''; return; }
    printf '%s' "${pool[RANDOM % ${#pool[@]}]}"
}

cpu_temp_c() {
    local f t
    for f in /sys/class/hwmon/hwmon*/temp1_input; do
        [[ -r $f ]] || continue
        read -r t < "$f"
        printf '%d°C' $(( t / 1000 ))
        return
    done
    printf 'N/A'
}

gpu_usage() {
    local f
    for f in /sys/class/drm/card*/device/gpu_busy_percent; do
        [[ -r $f ]] || continue
        local pct; read -r pct < "$f"
        printf '%d%%' "$pct"
        return
    done
    if command -v nvidia-smi >/dev/null 2>&1; then
        nvidia-smi --query-gpu=utilization.gpu --format=csv,noheader,nounits \
            2>/dev/null | { read -r pct; printf '%d%%' "${pct:-0}"; }
        return
    fi
    printf 'N/A'
}

print_banner() {
    printf '\033[1;31m%s\033[0m\n' ' ▟▛▜▙ █    █ ▛▀▜ ▟▛▀ █  █    █▀▀▖ █ ▀▀█▀▀ █▀▀'
    printf '\033[1;31m%s\033[0m\n' ' █ ▄▄ █    █  █  █    █▀▀█    █▀▀▖ █   █   █▀▀'
    printf '\033[1;31m%s\033[0m\n' ' ▜▄▄▛ █▄▄▖ █  █  ▜▄▄ █  █    █▄▄▖ █   █   █▄▄'
    printf '\033[1;37m%s\033[0m\n' '             [ 404 ]'
}

cpu_name_short() {
    local name
    name=$(awk -F': ' '/^model name/ {print $2; exit}' /proc/cpuinfo)
    name="${name//(R)/}"
    name="${name//(TM)/}"
    name="${name//Intel /}"
    name="${name//AMD /}"
    name="${name// CPU/}"
    name="${name// Processor/}"
    name="${name//Core /}"
    name="${name//Ryzen /R}"
    name="${name#*Gen }"
    name="$(echo "$name" | tr -s ' ' | sed 's/^ //;s/ $//')"
    printf '%s' "$name"
}

kernel_clean() {
    local k; k=$(uname -r)
    printf '%s' "${k%-cachyos}"
}

layout_dims() {
    case "$1" in
        side-by-side) printf '50 18' ;;
        vertical)     printf '25 26' ;;
        *)            printf '35 18' ;;  # centered + fallback
    esac
}

logo_fits() {
    local cols; cols=$(tput cols 2>/dev/null || echo 80)
    (( cols - 5 - 58 >= 8 ))
}

compute_sizes() {
    local def_w="$1" def_h="$2"
    local cols lines
    cols=$(tput cols 2>/dev/null || echo 80)
    lines=$(tput lines 2>/dev/null || echo 24)

    local pad=5 box=58
    local avail_w=$(( cols - pad - box ))
    local avail_h=$(( lines - 14 ))

    if (( avail_w < 8 )); then
        local c=$(( cols - 1 ))
        (( c > box + 1 )) && c=$(( box + 1 ))
        (( c < 20 )) && c=20
        printf '1 1 %d %d' "$c" "$(( c - 2 ))"
        return
    fi

    (( avail_h < 4 )) && avail_h=4

    local lw lh
    if (( avail_w * def_h <= avail_h * def_w )); then
        lw=$avail_w
        lh=$(( avail_w * def_h / def_w ))
    else
        lh=$avail_h
        lw=$(( avail_h * def_w / def_h ))
    fi
    if (( lw > def_w )); then
        lw=$def_w
        lh=$def_h
    fi
    (( lw < 8 )) && lw=8
    (( lh < 4 )) && lh=4

    local col=$(( lw + pad + box ))
    (( col >= cols )) && col=$(( cols - 1 ))
    (( col < 40 )) && col=40

    local bar=$(( col - lw - 7 ))
    (( bar < 10 )) && bar=10

    printf '%d %d %d %d' "$lw" "$lh" "$col" "$bar"
}

build_config() {
    local icon="$1" template_name="$2"
    local template="$TEMPLATE_DIR/${template_name}.jsonc"
    [[ -r $template ]] || { echo "Missing template: $template" >&2; exit 1; }

    local temp gpu kernel cpu
    kernel="$(kernel_clean)"
    temp="$(cpu_temp_c)"
    gpu="$(gpu_usage)"
    cpu="$(cpu_name_short)"

    local def_w def_h logo_w logo_h col bar_len bar
    read -r def_w def_h <<<"$(layout_dims "$template_name")"
    read -r logo_w logo_h col bar_len <<<"$(compute_sizes "$def_w" "$def_h")"
    bar=$(printf '─%.0s' $(seq 1 "$bar_len"))

    local icon_dir_disp="$ICON_DIR"

    sed \
        -e "s|@@ICON@@|${icon}|g" \
        -e "s|@@OS@@|BITE-OS|g" \
        -e "s|@@KERNEL@@|${kernel}|g" \
        -e "s|@@CPU_NAME@@|${cpu}|g" \
        -e "s|@@CPU_TEMP@@|${temp}|g" \
        -e "s|@@GPU_USAGE@@|${gpu}|g" \
        -e "s|@@LOGO_W@@|${logo_w}|g" \
        -e "s|@@LOGO_H@@|${logo_h}|g" \
        -e "s|@@COL@@|${col}|g" \
        -e "s|@@BAR@@|${bar}|g" \
        -e "s|@@ICON_DIR@@|${icon_dir_disp}|g" \
        "$template"
}

main() {
    local icon template cfg
    print_banner

    if ! images_supported; then
        if [[ -r $ASCII_LOGO ]]; then
            exec fastfetch --logo-type file --logo "$ASCII_LOGO"
        fi
        exec fastfetch --logo none
    fi

    icon=""
    if [[ ${GLITCH_FRESH_ROLL:-0} != 1 && -r $STATE_FILE ]]; then
        local cached
        cached="$(<"$STATE_FILE")"
        [[ -n $cached && -r $cached ]] && icon="$cached"
    fi
    if [[ -z $icon ]]; then
        icon="$(pick_icon)"
        [[ -n $icon ]] && printf '%s' "$icon" > "$STATE_FILE" 2>/dev/null || true
    fi
    if [[ -z $icon ]]; then
        if [[ -r $ASCII_LOGO ]]; then
            exec fastfetch --logo-type file --logo "$ASCII_LOGO"
        fi
        exec fastfetch --logo none
    fi

    template="$(classify_icon "$icon")"
    cfg="$(mktemp --tmpdir glitch-fetch.XXXX.jsonc)"
    trap 'rm -f "$cfg"' EXIT

    build_config "$icon" "$template" > "$cfg"

    if ! logo_fits; then
        exec fastfetch --config "$cfg" --logo none
    fi
    exec fastfetch --config "$cfg"
}

main "$@"
