#!/usr/bin/env bash
set -u

WALL_DIR="${CAELESTIA_WALLPAPERS_DIR:-$HOME/Pictures/Wallpapers}"
CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/caelestia/wallpapers"
mkdir -p "$CACHE_DIR"

shopt -s nullglob nocaseglob
for f in "$WALL_DIR"/*.{mp4,webm,mkv,mov,avi,gif,jpg,png,jpeg}; do
    [[ -f "$f" ]] || continue
    
    hash_name=$(echo -n "$f" | sha256sum | cut -d' ' -f1)
    thumb="$CACHE_DIR/$hash_name"

    if [[ ! -f "$thumb" ]] || [[ "$f" -nt "$thumb" ]]; then
        if [[ "$f" =~ \.(mp4|webm|mkv|mov|avi|gif)$ ]]; then
            ffmpeg -y -loglevel error -ss 0 -i "$f" -frames:v 1 -vf "scale=640:-2" "$thumb" 2>/dev/null
        else
            magick "$f" -resize 640x "$thumb" 2>/dev/null || cp "$f" "$thumb"
        fi
    fi
done
