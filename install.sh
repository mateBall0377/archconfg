#!/bin/bash
set -euo pipefail

# === Arch Linux Developer Workstation Setup ===
# Run as: chmod +x install.sh && ./install.sh

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

log()  { echo -e "${GREEN}[+]${NC} $1"; }
warn() { echo -e "${YELLOW}[!]${NC} $1"; }
err()  { echo -e "${RED}[-]${NC} $1"; }
info() { echo -e "${CYAN}[*]${NC} $1"; }

if [[ $EUID -eq 0 ]]; then
    err "Run this script as a normal user with sudo, NOT as root."
    exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HOME_DIR="$HOME"

log "Script dir: $SCRIPT_DIR"
log "Home dir:   $HOME_DIR"

# ──────────────────────────────────────────────
# 1. Update system & install base-devel
# ──────────────────────────────────────────────
log "Updating system..."
sudo pacman -Syu --noconfirm
sudo pacman -S --needed --noconfirm base-devel git curl wget

# ──────────────────────────────────────────────
# 2. GPU detection
# ──────────────────────────────────────────────
detect_gpu() {
    if lspci | grep -qi 'nvidia\|nvf'; then
        echo "nvidia"
    elif lspci | grep -qi 'amd\|ati'; then
        echo "amd"
    else
        echo "intel"
    fi
}
GPU=$(detect_gpu)
log "Detected GPU: $GPU"

# ──────────────────────────────────────────────
# 3. Package lists
# ──────────────────────────────────────────────
CORE_PKGS=(
    # Display server & compositor
    hyprland xdg-desktop-portal-hyprland xdg-desktop-portal-gtk
    polkit-kde-agent qt5-wayland qt6-wayland

    # Audio
    pipewire pipewire-pulse pipewire-alsa pipewire-jack wireplumber pavucontrol

    # Networking & Bluetooth
    networkmanager bluez bluez-utils

    # Bar, launcher, notifications
    waybar wofi dunst

    # Wallpaper & lock screen
    swww hyprlock hypridle

    # Screenshots & clipboard
    grim slurp swappy wl-clipboard cliphist

    # Media control
    playerctl

    # Terminal
    kitty

    # Shell
    zsh zsh-syntax-highlighting zsh-autosuggestions starship

    # Fonts
    ttf-jetbrains-mono-nerd ttf-firacode-nerd
    noto-fonts-emoji noto-fonts-cjk noto-fonts

    # Development
    cmake gcc make clang gdb lldb
    python python-pip python-virtualenv
    nodejs npm
    docker docker-compose
    rustup go
    neovim git-lfs github-cli

    # Search & CLI tools
    fzf ripgrep fd bat eza
    htop btop fastfetch

    # Browser
    firefox

    # Communication & VPN
    telegram-desktop
    v2ray

    # Gaming
    steam lutris wine wine-mono wine-gecko gamemode mangohud
    vulkan-tools lib32-vulkan-tools

    # Media
    mpv gimp obs-studio

    # File manager
    nautilus gvfs

    # Archives
    unzip unrar p7zip

    # Misc
    brightnessctl
)

NVIDIA_PKGS=(nvidia nvidia-utils nvidia-settings lib32-nvidia-utils nvidia-dkms)
AMD_PKGS=(mesa lib32-mesa vulkan-radeon lib32-vulkan-radeon xf86-video-amdgpu)
INTEL_PKGS=(mesa lib32-mesa vulkan-intel lib32-vulkan-intel xf86-video-intel)

AUR_PKGS=(
    visual-studio-code-bin
    wlogout
    nwg-look
    nekoray
)

log "Installing ${#CORE_PKGS[@]} official packages..."

case $GPU in
    nvidia) sudo pacman -S --needed --noconfirm "${CORE_PKGS[@]}" "${NVIDIA_PKGS[@]}" ;;
    amd)    sudo pacman -S --needed --noconfirm "${CORE_PKGS[@]}" "${AMD_PKGS[@]}" ;;
    intel)  sudo pacman -S --needed --noconfirm "${CORE_PKGS[@]}" "${INTEL_PKGS[@]}" ;;
esac

# ──────────────────────────────────────────────
# 4. Install paru (AUR helper)
# ──────────────────────────────────────────────
if ! command -v paru &>/dev/null; then
    log "Installing paru..."
    TMP_PARU=$(mktemp -d)
    git clone https://aur.archlinux.org/paru.git "$TMP_PARU"
    pushd "$TMP_PARU"
    makepkg -si --noconfirm
    popd
    rm -rf "$TMP_PARU"
else
    log "paru already installed"
fi

# ──────────────────────────────────────────────
# 5. Install AUR packages
# ──────────────────────────────────────────────
if [[ ${#AUR_PKGS[@]} -gt 0 ]]; then
    log "Installing AUR packages: ${AUR_PKGS[*]}"
    paru -S --needed --noconfirm "${AUR_PKGS[@]}"
fi

# ──────────────────────────────────────────────
# 6. Enable services
# ──────────────────────────────────────────────
log "Enabling services..."
sudo systemctl enable NetworkManager
sudo systemctl enable bluetooth
sudo systemctl enable docker

sudo usermod -aG docker "$USER"

# ──────────────────────────────────────────────
# 7. Copy configs (to ~/.config)
# ──────────────────────────────────────────────
if [[ -d "$SCRIPT_DIR/config" ]]; then
    log "Copying configs..."
    mkdir -p "$HOME_DIR/.config"
    cp -r "$SCRIPT_DIR/config/." "$HOME_DIR/.config/"
    chown -R "$USER:$USER" "$HOME_DIR/.config" 2>/dev/null || true
    log "Configs copied to ~/.config"

    # Move .zshrc to home dir
    if [[ -f "$HOME_DIR/.config/.zshrc" ]]; then
        mv "$HOME_DIR/.config/.zshrc" "$HOME_DIR/.zshrc"
        log ".zshrc moved to ~"
    fi
else
    warn "No config/ directory found in $SCRIPT_DIR"
fi

# ──────────────────────────────────────────────
# 8. Install scripts & systemd services
# ──────────────────────────────────────────────
if [[ -d "$SCRIPT_DIR/scripts" ]]; then
    log "Installing scripts to ~/.local/bin..."
    mkdir -p "$HOME_DIR/.local/bin"
    cp -r "$SCRIPT_DIR/scripts/." "$HOME_DIR/.local/bin/"
    chmod +x "$HOME_DIR/.local/bin/"*
    chown -R "$USER:$USER" "$HOME_DIR/.local/bin" 2>/dev/null || true
fi

if [[ -d "$SCRIPT_DIR/systemd" ]]; then
    log "Installing systemd user services..."
    mkdir -p "$HOME_DIR/.config/systemd/user"
    cp -r "$SCRIPT_DIR/systemd/." "$HOME_DIR/.config/systemd/user/"
    chown -R "$USER:$USER" "$HOME_DIR/.config/systemd" 2>/dev/null || true
fi

# ──────────────────────────────────────────────
# 9. Setup VPN (v2ray user service)
# ──────────────────────────────────────────────
if command -v v2ray &>/dev/null && [[ -f "$HOME_DIR/.config/systemd/user/v2ray.service" ]]; then
    log "Setting up v2ray user service..."
    mkdir -p "$HOME_DIR/.config/v2ray"
    # Create placeholder config if none exists
    if [[ ! -f "$HOME_DIR/.config/v2ray/config.json" ]]; then
        cat > "$HOME_DIR/.config/v2ray/config.json" << 'V2RAYCONF'
{
  "log": { "loglevel": "warning" },
  "inbounds": [{
    "port": 10808,
    "listen": "127.0.0.1",
    "protocol": "socks",
    "settings": { "udp": true }
  }, {
    "port": 10809,
    "listen": "127.0.0.1",
    "protocol": "http"
  }],
  "outbounds": [{ "protocol": "freedom" }]
}
V2RAYCONF
        warn "Placeholder v2ray config created — replace with your VLESS config!"
        warn "Edit: ~/.config/v2ray/config.json"
        warn "Or use nekoray to import your config."
    fi
    chown -R "$USER:$USER" "$HOME_DIR/.config/v2ray"
    systemctl --user daemon-reload
    systemctl --user enable v2ray.service 2>/dev/null || true
    log "v2ray user service ready. Toggle VPN: Super+N"
fi

# ──────────────────────────────────────────────
# 10. Setup ZSH
# ──────────────────────────────────────────────
if command -v zsh &>/dev/null; then
    log "Setting zsh as default shell..."
    sudo chsh -s "$(which zsh)" "$USER"
fi

# ──────────────────────────────────────────────
# 11. Rust stable
# ──────────────────────────────────────────────
if command -v rustup &>/dev/null; then
    log "Installing Rust stable toolchain..."
    rustup default stable
fi

# ──────────────────────────────────────────────
# 12. Final message
# ──────────────────────────────────────────────
echo ""
echo "=============================================="
echo -e "  ${GREEN}Installation complete!${NC}"
echo "=============================================="
echo ""
echo "Hotkeys (Super = Win key):"
echo "  Super+Q    Terminal     (kitty)"
echo "  Super+D    Apps         (wofi)"
echo "  Super+E    Files        (nautilus)"
echo "  Super+N    VPN toggle   (v2ray)"
echo "  Super+L    Lock screen  (hyprlock)"
echo "  Print      Screenshot   (region)"
echo ""
echo "  GPU driver: $GPU installed"
echo "  Configs:    ~/.config/{hypr,waybar,kitty,wofi,dunst}"
echo "  VPN config: ~/.config/v2ray/config.json"
echo "  VPN client: nekoray (GUI) — autostarted in tray"
echo ""
echo "  Next: sudo reboot"
echo ""
