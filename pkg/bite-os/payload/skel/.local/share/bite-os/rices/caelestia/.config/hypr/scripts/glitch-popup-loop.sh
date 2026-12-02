#!/usr/bin/env bash

set -u

STATE="$HOME/.cache/bite-os/glitch.state"
STAGE="$HOME/.bite-os-stage"
SKULL=""
for c in "$STAGE/skull.gif" "$STAGE/fangs.png"; do
    [[ -f "$c" ]] && { SKULL="$c"; break; }
done

pick_hack_cmd() {
    local cmds=()
    command -v cmatrix   >/dev/null && cmds+=("cmatrix -b -u 8 -C green")
    command -v cmatrix   >/dev/null && cmds+=("cmatrix -b -u 6 -C red")
    command -v pipes.sh  >/dev/null && cmds+=("pipes.sh -t 0 -p 4 -f 75")
    command -v pipes.sh  >/dev/null && cmds+=("pipes.sh -t 1 -p 6 -f 60")
    [[ ${#cmds[@]} -eq 0 ]] && { echo "echo 'No hacker tools installed'; sleep 8"; return; }
    printf '%s' "${cmds[$((RANDOM % ${#cmds[@]}))]}"
}

slot_idx=0
next_slot() {
    slot_idx=$(( (slot_idx + 1) % 4 ))
    echo $(( slot_idx + 1 ))
}

flash_skull() {
    [[ -z "$SKULL" ]] && return 0
    setsid -f mpv --no-config --really-quiet --no-audio \
        --no-osc --no-osd-bar --no-input-default-bindings \
        --no-border --keep-open=no --loop=no --length=1.4 \
        --wayland-app-id=bite-skull --x11-name=bite-skull --title=bite-skull \
        "$SKULL" >/dev/null 2>&1
    local waited=0
    while pgrep -fa "wayland-app-id=bite-skull" >/dev/null 2>&1; do
        sleep 0.4
        waited=$((waited + 1))
        [[ $waited -gt 12 ]] && break
        [[ -f "$STATE" ]] || break
    done
}

pop_terminal() {
    local slot
    slot="$(next_slot)"
    local cmd
    cmd="$(pick_hack_cmd)"
    setsid -f kitty \
        --class "bite-hack-$slot" --title "bite-hack-$slot" \
        -o background_opacity=0.85 \
        -o background=#000000 \
        -o foreground=#39ff7a \
        -o cursor_shape=block -o cursor_blink_interval=0 \
        -o font_size=9 -o window_padding_width=6 \
        -o confirm_os_window_close=0 \
        -o "map escape close_window" \
        -o "map ctrl+q close_window" \
        -o "map ctrl+w close_window" \
        sh -c "$cmd" >/dev/null 2>&1 &
    disown

    local hold=$(( RANDOM % 5 + 4 ))
    local elapsed=0
    while pgrep -f "kitty --class bite-hack-$slot" >/dev/null 2>&1; do
        sleep 1
        elapsed=$((elapsed + 1))
        [[ $elapsed -ge $hold ]] && {
            pkill -f "kitty --class bite-hack-$slot" 2>/dev/null
            break
        }
        [[ -f "$STATE" ]] || { pkill -f "kitty --class bite-hack-$slot" 2>/dev/null; break; }
    done
}

sleep 6

while [[ -f "$STATE" && "$(cat "$STATE" 2>/dev/null)" == "on" ]]; do
    if (( RANDOM % 100 < 35 )); then
        flash_skull
    else
        pop_terminal
    fi
    sleep $(( RANDOM % 11 + 10 ))
done
