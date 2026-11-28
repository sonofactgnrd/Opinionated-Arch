#!/usr/bin/env bash

OPTIONS="  Lock\n  Logout\n  Reboot\n  Shut Down"

CHOICE=$(echo -e "$OPTIONS" | wofi --dmenu --prompt "Power" --width 260 --height 210)

[ -z "$CHOICE" ] && exit 0

case "$CHOICE" in
  *"Lock")
    if command -v hyprlock >/dev/null 2>&1; then
        hyprlock
    else
        loginctl lock-session
    fi
    ;;
  *"Logout")
 hyprctl dispatch 'hl.dsp.exit()'   
;;
  *"Reboot")
    systemctl reboot
    ;;
  *"Shut Down")
    systemctl poweroff
    ;;
esac
