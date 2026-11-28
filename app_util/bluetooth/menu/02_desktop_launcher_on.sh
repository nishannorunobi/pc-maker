#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 02_desktop_launcher_on.sh — a "Bluetooth" icon in the app menu + on the desktop that opens the menu
#
# What for    double-click → a terminal with menu/01_bluetooth_menu.sh — no typing at all
# Writes      ~/.local/share/applications/pc-maker-bluetooth.desktop (+ a copy on ~/Desktop when it exists)
# How         bash app_util/bluetooth/menu/02_desktop_launcher_on.sh  (no sudo)
# Safe        twice: the same file is written again · remove: menu/03_desktop_launcher_off.sh
# Story       PCMAKER-37 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
APP_FILE="$HOME/.local/share/applications/pc-maker-bluetooth.desktop"
DESKTOP_DIR="$HOME/Desktop"

source "$(cd "$(dirname "$0")" && pwd)/../lib/bluetooth_common.sh"
bt_start "$@"
MENU="$(cd "$(dirname "$0")" && pwd)/01_bluetooth_menu.sh"

mkdir -p "$(dirname "$APP_FILE")"
cat > "$APP_FILE" <<DESKTOP
[Desktop Entry]
Type=Application
Name=Bluetooth (pc-maker)
Comment=Fix · pair · connect · sound — every Bluetooth script of pc-maker
Exec=bash -c 'bash "$MENU"; echo; read -r -p "press Enter to close " _'
Terminal=true
Icon=bluetooth
Categories=Settings;HardwareSettings;
DESKTOP
chmod +x "$APP_FILE"
bt_say ok "✓ app menu: $APP_FILE"
if [ -d "$DESKTOP_DIR" ]; then
    cp "$APP_FILE" "$DESKTOP_DIR/pc-maker-bluetooth.desktop"; chmod +x "$DESKTOP_DIR/pc-maker-bluetooth.desktop"
    bt_say ok "✓ desktop icon: $DESKTOP_DIR/pc-maker-bluetooth.desktop"
    bt_say info "first double-click: your desktop may ask to 'trust' / 'allow launching' it once"
fi
