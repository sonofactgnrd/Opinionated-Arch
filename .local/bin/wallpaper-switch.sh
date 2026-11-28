#!/usr/bin/env bash

WALL_DIR="$HOME/Wallpapers"

# Ensure awww-daemon is running
if ! pgrep -x "awww-daemon" >/dev/null; then
    awww-daemon >/dev/null 2>&1 &
    sleep 0.5
fi

# Gather image filenames
IMAGES=$(find "$WALL_DIR" -maxdepth 1 -type f \( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" -o -iname "*.webp" \) -printf "%f\n" | sort)

if [ -z "$IMAGES" ]; then
    notify-send "Wallpaper Switcher" "No images found in $WALL_DIR" 2>/dev/null
    exit 1
fi

CHOICE=$(printf "%s\n" "$IMAGES" | wofi --dmenu --prompt "Select Wallpaper")
[ -z "$CHOICE" ] && exit 0

awww img "$WALL_DIR/$CHOICE" --transition-type grow --transition-pos center --transition-duration 1
