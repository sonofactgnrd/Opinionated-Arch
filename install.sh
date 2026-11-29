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
    pulseaudio
    pulseaudio-alsa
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

# --- 3. Safe Symlink Function (No Overwrites) ---
link_item() {
    local src="$1"
    local dest="$2"

    # Skip if already linked to this exact repo path
    if [ -L "$dest" ] && [ "$(readlink "$dest")" == "$src" ]; then
        echo "[OK] $dest already linked."
        return
    fi

    # Back up existing directory, file, or conflicting symlink
    if [ -e "$dest" ] || [ -L "$dest" ]; then
        echo "[BACKUP] Moving existing $dest -> $BACKUP_DIR/"
        mkdir -p "$BACKUP_DIR"
        mv "$dest" "$BACKUP_DIR/"
    fi

    mkdir -p "$(dirname "$dest")"
    ln -s "$src" "$dest"
    echo "[LINKED] $src -> $dest"
}

# --- 4. Deploy .config (App by App) ---
echo ":: Linking .config directories..."
for item in "$DOTFILES_DIR/.config/"*; do
    [ -e "$item" ] || continue
    link_item "$item" "$HOME/.config/$(basename "$item")"
done

# --- 5. Deploy .local/bin Scripts (Script by Script) ---
echo ":: Linking .local/bin scripts..."
for script in "$DOTFILES_DIR/.local/bin/"*; do
    [ -e "$script" ] || continue
    chmod +x "$script"
    link_item "$script" "$HOME/.local/bin/$(basename "$script")"
done

# --- 6. Deploy Wallpapers ---
if [ -d "$DOTFILES_DIR/Wallpapers" ]; then
    echo ":: Linking Wallpapers..."
    # Change to "$HOME/Wallpapers" if your scripts look there instead
    link_item "$DOTFILES_DIR/Wallpapers" "$HOME/Pictures/Wallpapers"
fi

# --- 7. Configure keyd (Caps Lock -> Escape) ---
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

# --- 8. Limit Battery Charging to 80% ---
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
    echo "[SKIP] Hardware battery threshold interface not found (may require vendor-specific tool or BIOS setting)."
fi

echo ":: Setup complete!"
