#!/usr/bin/env bash

THEMES="Dracula\nNord\nTokyo Night"
CHOICE=$(echo -e "$THEMES" | wofi --dmenu --prompt "Select Theme")

[ -z "$CHOICE" ] && exit 0

case "$CHOICE" in
  "Dracula")
    ACTIVE='{"rgba(bd93f9ee)"}'
    INACTIVE="rgba(44475aaa)"
    BG="#282a36"
    SURFACE="#44475a"
    FG="#f8f8f2"
    ACCENT="#bd93f9"
    ACCENT2="#ff79c6"
    BG_RGB="40, 42, 54"
    FG_RGB="248, 248, 242"
    ACCENT_RGB="189, 147, 249"
    ;;
  "Nord")
    ACTIVE='{"rgba(88c0d0ee)"}'
    INACTIVE="rgba(3b4252aa)"
    BG="#2e3440"
    SURFACE="#3b4252"
    FG="#eceff4"
    ACCENT="#88c0d0"
    ACCENT2="#81a1c1"
    BG_RGB="46, 52, 64"
    FG_RGB="236, 239, 244"
    ACCENT_RGB="136, 192, 208"
    ;;
  "Tokyo Night")
    ACTIVE='{"rgba(7aa2f7ee)"}'
    INACTIVE="rgba(24283baa)"
    BG="#1a1b26"
    SURFACE="#24283b"
    FG="#c0caf5"
    ACCENT="#7aa2f7"
    ACCENT2="#bb9af7"
    BG_RGB="26, 27, 38"
    FG_RGB="192, 202, 245"
    ACCENT_RGB="122, 162, 247"
    ;;
esac

# 1. Hyprland Lua theme (~/.config/hypr/theme.lua)
cat > "$HOME/.config/hypr/theme.lua" << THEMEEOF
return {
    active_border = { colors = $ACTIVE, angle = 45 },
    inactive_border = "$INACTIVE",
}
THEMEEOF

# 2. Kitty theme (~/.config/kitty/theme.conf)
cat > "$HOME/.config/kitty/theme.conf" << THEMEEOF
background $BG
foreground $FG
THEMEEOF

# 3. Waybar CSS (~/.config/waybar/style.css)
cat > "$HOME/.config/waybar/style.css" << THEMEEOF
@define-color bg $BG;
@define-color surface $SURFACE;
@define-color fg $FG;
@define-color accent $ACCENT;
@define-color accent2 $ACCENT2;

* {
    font-family: "FiraCode Nerd Font", "JetBrainsMono Nerd Font", sans-serif;
    font-size: 13px;
}

window#waybar {
    background-color: transparent;
}

window#waybar > box {
    background-color: @bg;
    color: @fg;
    border-radius: 12px;
    border: 2px solid @accent;
    padding: 2px 10px;
}

#workspaces button {
    min-width: 24px;
    min-height: 24px;
    padding: 0;
    margin: 2px 0px;
    border: none;
    border-radius: 999px;
    color: @fg;
    background: transparent;
}

#workspaces button.empty {
    opacity: 0.4;
}

#workspaces button:not(.empty) {
    color: @accent2;
    font-weight: bold;
}

#workspaces button.active {
    background-color: @accent;
    color: @bg;
    font-weight: bold;
}

#clock {
    padding: 0 12px;
    margin: 2px 0;
    border: none;
    background: transparent;
    color: @fg;
    font-weight: bold;
}

#pulseaudio, #battery, #custom-power {
    padding: 0 4px;
    margin: 2px 0px;
    border: none;
    background: transparent;
    color: @fg;
}
THEMEEOF

# 4. Wofi CSS (~/.config/wofi/style.css)
mkdir -p "$HOME/.config/wofi"
cat > "$HOME/.config/wofi/style.css" << THEMEEOF
* {
    font-family: "FiraCode Nerd Font", "JetBrainsMono Nerd Font", sans-serif;
    font-size: 13px;
}

window {
    margin: 0px;
    border: none;
    background-color: transparent;
}

#outer-box {
    margin: 0px;
    border: 2px solid $ACCENT;
    border-radius: 12px;
    background-color: $BG;
}

#input {
    margin: 10px 10px 6px 10px;
    padding: 6px 10px;
    border: none;
    border-radius: 8px;
    color: $FG;
    background-color: $SURFACE;
}

#input:focus {
    outline: none;
    box-shadow: none;
}

#inner-box {
    margin: 4px 10px 10px 10px;
    border: none;
    background-color: transparent;
}

#scroll {
    margin: 0px;
    border: none;
}

#text {
    margin: 0px 6px;
    border: none;
    color: $FG;
}

#entry {
    padding: 6px 8px;
    border-radius: 8px;
    background-color: transparent;
}

#entry:selected {
    background-color: $ACCENT;
    outline: none;
}

#entry:selected #text {
    color: $BG;
    font-weight: bold;
}
THEMEEOF

# 5. Hyprlock config (~/.config/hypr/hyprlock.conf)
cat > "$HOME/.config/hypr/hyprlock.conf" << THEMEEOF
general {
    hide_cursor = true
    grace = 0
}

background {
    monitor =
    path = screenshot
    blur_passes = 3
    blur_size = 7
    brightness = 0.75
}

label {
    monitor =
    text = cmd[update:1000] date +"%I:%M %p"
    color = rgba($FG_RGB, 1.0)
    font_size = 64
    font_family = FiraCode Nerd Font
    position = 0, 110
    halign = center
    valign = center
}

label {
    monitor =
    text = cmd[update:60000] date +"%A, %B %d"
    color = rgba($ACCENT_RGB, 1.0)
    font_size = 18
    font_family = FiraCode Nerd Font
    position = 0, 45
    halign = center
    valign = center
}

input-field {
    monitor =
    size = 260, 44
    outline_thickness = 2
    dots_size = 0.25
    dots_spacing = 0.25
    dots_center = true
    outer_color = rgba($ACCENT_RGB, 1.0)
    inner_color = rgba($BG_RGB, 0.9)
    font_color = rgba($FG_RGB, 1.0)
    fade_on_empty = false
    placeholder_text = <span foreground="##cdd6f488">Password...</span>
    rounding = 12
    check_color = rgba($ACCENT_RGB, 1.0)
    fail_color = rgba(243, 139, 168, 1.0)
    position = 0, -40
    halign = center
    valign = center
}
THEMEEOF

# 6. Reload Hyprland, Kitty, and Waybar
hyprctl reload
kill -SIGUSR1 $(pidof kitty) 2>/dev/null
systemctl --user restart waybar.service 2>/dev/null || (pkill waybar; waybar >/dev/null 2>&1 &)
