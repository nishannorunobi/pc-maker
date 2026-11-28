#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 03_desktop_launcher_off.sh — remove the "Bluetooth" icon (app menu + desktop)
#
# What for    undo menu/02_desktop_launcher_on.sh — the scripts themselves stay
# How         bash app_util/bluetooth/menu/03_desktop_launcher_off.sh (no sudo)
# Safe        twice: nothing there → "nothing to do"
# Story       PCMAKER-37 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
APP_FILE="$HOME/.local/share/applications/pc-maker-bluetooth.desktop"
DESKTOP_FILE="$HOME/Desktop/pc-maker-bluetooth.desktop"

source "$(cd "$(dirname "$0")" && pwd)/../lib/bluetooth_common.sh"
bt_start "$@"

removed=0
for f in "$APP_FILE" "$DESKTOP_FILE"; do
    [ -f "$f" ] && { rm "$f"; bt_say ok "✓ removed $f"; removed=1; }
done
[ $removed = 1 ] || bt_say info "nothing to do — no launcher found"
