#!/usr/bin/env bash
set -uo pipefail

CACHE_DIR="$HOME/.cache/quickshell/wallpaper_picker"
CACHE="$CACHE_DIR/current_wallpaper.png"
SOURCE="$CACHE_DIR/current_source"
DEFAULT="$HOME/.config/glitch/wallpapers/bite-os-default.png"
MPV_OPTS='loop --no-audio --hwdec=auto --profile=high-quality --video-sync=display-resample --interpolation --tscale=oversample'

for _ in $(seq 1 30); do
    awww query >/dev/null 2>&1 && break
    sleep 0.2
done

WALL=""
[[ -s "$SOURCE" ]] && WALL="$(< "$SOURCE")"
[[ -n "$WALL" && -f "$WALL" ]] || WALL=""
if [[ -z "$WALL" ]]; then
    [[ -f "$CACHE" ]] && WALL="$CACHE" || WALL="$DEFAULT"
fi
[[ -f "$WALL" ]] || exit 0

kill_mpvpaper() {
    pkill -CONT -x mpvpaper 2>/dev/null || true
    pkill -TERM -x mpvpaper 2>/dev/null || true
    for _ in $(seq 1 10); do pgrep -x mpvpaper >/dev/null 2>&1 || break; sleep 0.1; done
    pkill -KILL -x mpvpaper 2>/dev/null || true
}

ext="${WALL##*.}"; ext="${ext,,}"
case "$ext" in
    mp4|webm|mkv|mov|avi)
        kill_mpvpaper
        setsid -f mpvpaper -o "$MPV_OPTS" '*' "$WALL" >/dev/null 2>&1 8>&- </dev/null
        [[ -f "$CACHE" ]] && awww img "$CACHE" --transition-type none >/dev/null 2>&1 || true
        ;;
    *)
        kill_mpvpaper
        awww img "$WALL" \
            --transition-type fade --transition-fps 144 --transition-duration 1 \
            >/dev/null 2>&1 || true
        ;;
esac
exit 0
