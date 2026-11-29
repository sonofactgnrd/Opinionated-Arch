#!/usr/bin/env bash
set -e

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_DIR="$HOME/.dotfiles_backup_$(date +%Y%m%d_%H%M%S)"

# --- 1. Official Arch Packages (pacman) ---
OFFICIAL_PKGS=(
    git
    base-devel
    curl
    neovim
    hyprland
    hyprlock
    awww
    wofi
    waybar
    kitty
    pipewire
    pipewire-pulse
    pipewire-alsa
    pipewire-jack
    wireplumber
    ttf-firacode-nerd
    ttf-jetbrains-mono-nerd
    bat
    swappy
    ripgrep
    fd
    zoxide
    eza
    keyd
)

# --- 2. AUR Packages (yay) ---
AUR_PKGS=(
    brave-bin
    maplemono-nf
    tlrc-bin
)

echo ":: Installing official Arch packages..."
sudo pacman -Syu --needed --noconfirm "${OFFICIAL_PKGS[@]}"

# Bootstrap yay if not installed
if ! command -v yay &> /dev/null; then
    echo ":: Bootstrapping yay..."
    git clone https://aur.archlinux.org/yay.git /tmp/yay
    (cd /tmp/yay && makepkg -si --noconfirm)
    rm -rf /tmp/yay
fi

echo ":: Installing AUR packages..."
yay -S --needed --noconfirm "${AUR_PKGS[@]}"

# --- 3. Enable PipeWire User Services ---
echo ":: Enabling PipeWire audio services..."
systemctl --user enable --now pipewire.socket pipewire-pulse.socket wireplumber.service 2>/dev/null || \
    systemctl --user enable pipewire.socket pipewire-pulse.socket wireplumber.service

# --- 4. Safe Symlink Function (No Overwrites) ---
link_item() {
    local src="$1"
    local dest="$2"

    if [ -L "$dest" ] && [ "$(readlink "$dest")" == "$src" ]; then
        echo "[OK] $dest already linked."
        return
    fi

    if [ -e "$dest" ] || [ -L "$dest" ]; then
        echo "[BACKUP] Moving existing $dest -> $BACKUP_DIR/"
        mkdir -p "$BACKUP_DIR"
        mv "$dest" "$BACKUP_DIR/"
    fi

    mkdir -p "$(dirname "$dest")"
    ln -s "$src" "$dest"
    echo "[LINKED] $src -> $dest"
}

# --- 5. Deploy .config (App by App) ---
echo ":: Linking .config directories..."
for item in "$DOTFILES_DIR/.config/"*; do
    [ -e "$item" ] || continue
    link_item "$item" "$HOME/.config/$(basename "$item")"
done

# --- 6. Deploy .local/bin Scripts (Script by Script) ---
echo ":: Linking .local/bin scripts..."
for script in "$DOTFILES_DIR/.local/bin/"*; do
    [ -e "$script" ] || continue
    chmod +x "$script"
    link_item "$script" "$HOME/.local/bin/$(basename "$script")"
done

# --- 7. Deploy Wallpapers ---

systemctl --user disable --now awww.service 2>/dev/null
awww-daemon >/dev/null 2>&1 &
sleep 0.5
~/.local/bin/wallpaper-switch.sh

if [ -d "$DOTFILES_DIR/Wallpapers" ]; then
    echo ":: Linking Wallpapers..."
    link_item "$DOTFILES_DIR/Wallpapers" "$HOME/Wallpapers"
fi

# --- 8. Configure keyd (Caps Lock -> Escape) ---
echo ":: Configuring keyd (Caps Lock -> Escape)..."
sudo mkdir -p /etc/keyd
if [ ! -f /etc/keyd/default.conf ]; then
    sudo tee /etc/keyd/default.conf > /dev/null << 'EOF'
[ids]
*

[main]
capslock = esc
EOF
    echo "[CREATED] /etc/keyd/default.conf"
else
    echo "[OK] /etc/keyd/default.conf already exists (skipped overwrite)."
fi

sudo systemctl enable --now keyd
sudo keyd reload

systemctl --user enable --now waybar   

# --- 9. Limit Battery Charging to 80% ---
echo ":: Configuring 80% battery charge limit..."
if ls /sys/class/power_supply/BAT*/charge_control_end_threshold &> /dev/null; then
    if [ ! -f /etc/systemd/system/battery-charge-threshold.service ]; then
        sudo tee /etc/systemd/system/battery-charge-threshold.service > /dev/null << 'EOF'
[Unit]
Description=Set the battery charge threshold to 80%
After=multi-user.target suspend.target hibernate.target hybrid-sleep.target suspend-then-hibernate.target

[Service]
Type=oneshot
ExecStart=/bin/sh -c 'for bat in /sys/class/power_supply/BAT*/charge_control_end_threshold; do echo 80 > "$bat"; done'

[Install]
WantedBy=multi-user.target suspend.target hibernate.target hybrid-sleep.target suspend-then-hibernate.target
EOF
        echo "[CREATED] battery-charge-threshold.service"
    else
        echo "[OK] battery-charge-threshold.service already exists (skipped overwrite)."
    fi

    sudo systemctl enable --now battery-charge-threshold.service
else
    echo "[SKIP] Hardware battery threshold interface not found."
fi

# --- 10. Start awww-daemon & Waybar Immediately ---
echo ":: Starting awww-daemon and waybar..."
if [ -n "$WAYLAND_DISPLAY" ]; then
    if ! pgrep -x "awww-daemon" > /dev/null; then
        setsid -f awww-daemon > /dev/null 2>&1
        echo "[STARTED] awww-daemon"
    else
        echo "[OK] awww-daemon is already running."
    fi

    if ! pgrep -x "waybar" > /dev/null; then
        setsid -f waybar > /dev/null 2>&1
        echo "[STARTED] waybar"
    else
        echo "[OK] waybar is already running."
    fi
else
    echo "[SKIP] Not inside an active Wayland session (will launch on login)."
fi

echo ":: Setup complete!"

# --- 11. Prompt to Reboot ---
read -rp ":: Would you like to reboot now? [Y/n]: " REBOOT_CHOICE
if [[ -z "$REBOOT_CHOICE" || "$REBOOT_CHOICE" =~ ^[Yy]$ ]]; then
    echo ":: Rebooting..."
    sudo reboot
else
    echo ":: Reboot skipped. Please reboot later to ensure all services and environment changes take full effect."
fi
