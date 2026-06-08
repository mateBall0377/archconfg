#!/bin/bash
set -euo pipefail

# === Sync configs FROM system BACK to repo ===
# Run from the repo root: ./sync-back.sh
# Pulls your live ~/.config edits back here so you can git commit.

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

log()  { echo -e "${GREEN}[+]${NC} $1"; }
warn() { echo -e "${YELLOW}[!]${NC} $1"; }
err()  { echo -e "${RED}[-]${NC} $1"; }

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HOME_DIR="$HOME"

log "Repo:  $SCRIPT_DIR"
log "Home:  $HOME_DIR"

# ── Config dirs to sync ──────────────────────────
CONFIG_DIRS=(
    "hypr"
    "waybar"
    "kitty"
    "wofi"
    "dunst"
    "fastfetch"
)

for dir in "${CONFIG_DIRS[@]}"; do
    SRC="$HOME_DIR/.config/$dir"
    DST="$SCRIPT_DIR/config/$dir"
    if [[ -d "$SRC" ]]; then
        mkdir -p "$DST"
        rsync -av --delete "$SRC/" "$DST/"
        log "synced: $dir"
    else
        warn "skipped (not found): ~/.config/$dir"
    fi
done

# ── Single config files ──────────────────────────
sync_file() {
    local src="$HOME_DIR/.config/$1"
    local dst="$SCRIPT_DIR/config/$1"
    if [[ -f "$src" ]]; then
        cp "$src" "$dst"
        log "synced: $1"
    else
        warn "skipped (not found): ~/.config/$1"
    fi
}

sync_file "starship.toml"

# ── Dotfiles from home ───────────────────────────
if [[ -f "$HOME_DIR/.zshrc" ]]; then
    cp "$HOME_DIR/.zshrc" "$SCRIPT_DIR/config/.zshrc"
    log "synced: .zshrc"
else
    warn "skipped (not found): ~/.zshrc"
fi

# ── Scripts ──────────────────────────────────────
if [[ -f "$HOME_DIR/.local/bin/vpn-toggle" ]]; then
    cp "$HOME_DIR/.local/bin/vpn-toggle" "$SCRIPT_DIR/scripts/vpn-toggle.sh"
    log "synced: vpn-toggle"
else
    warn "skipped (not found): ~/.local/bin/vpn-toggle"
fi

# ── Systemd units ────────────────────────────────
if [[ -f "$HOME_DIR/.config/systemd/user/v2ray.service" ]]; then
    cp "$HOME_DIR/.config/systemd/user/v2ray.service" "$SCRIPT_DIR/systemd/v2ray.service"
    log "synced: v2ray.service"
fi

# ── V2Ray config (OPTIONAL — be careful, contains keys!) ──
if [[ -f "$HOME_DIR/.config/v2ray/config.json" ]]; then
    warn "Skipping ~/.config/v2ray/config.json (contains VPN keys — sync manually if needed)"
    # Uncomment next line if you want it synced:
    # cp "$HOME_DIR/.config/v2ray/config.json" "$SCRIPT_DIR/config/v2ray/config.json"
fi

echo ""
log "Done. Review changes with:  git diff"
log "Then:                       git add -A && git commit -m 'update configs'"
