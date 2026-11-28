#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 12_auto_connect_at_login_on.sh — connect your saved devices by themselves at every login
#
# What for    log in → after a few seconds every device of devices/devices.conf connects, no typing
# Writes      ~/.config/autostart/pc-maker-bluetooth-connect.desktop (runs 02_connect_device.sh, BT_CONNECT_ALL=1;
#             its messages → the mirror log of 02_connect_device.sh)
# How         bash app_util/bluetooth/devices/12_auto_connect_at_login_on.sh   (no sudo)
# Safe        twice: the same file again · off: devices/13_auto_connect_at_login_off.sh
# Test        bash app_util/bluetooth/devices/test_devices.sh         (fakes only)
# Story       PCMAKER-69 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
AUTOSTART_FILE="$HOME/.config/autostart/pc-maker-bluetooth-connect.desktop"
DELAY_SECONDS=10

source "$(cd "$(dirname "$0")" && pwd)/../lib/bluetooth_common.sh"
source "$(cd "$(dirname "$0")" && pwd)/../lib/devices_common.sh"
bt_start "$@"
CONNECT="$(cd "$(dirname "$0")" && pwd)/02_connect_device.sh"

bt_saved_devices any
[ ${#PICK_LINES[@]} -gt 0 ] || bt_say warn "⚠ no saved device yet — pair one first: bash app_util/bluetooth/devices/01_pair_device.sh"
mkdir -p "$(dirname "$AUTOSTART_FILE")"
cat > "$AUTOSTART_FILE" <<DESKTOP
[Desktop Entry]
Type=Application
Name=Bluetooth auto-connect (pc-maker)
Exec=bash -c 'sleep $DELAY_SECONDS; BT_CONNECT_ALL=1 bash "$CONNECT"'
Terminal=false
X-GNOME-Autostart-enabled=true
DESKTOP
bt_say ok "✓ at every login your saved devices connect ($AUTOSTART_FILE)"
