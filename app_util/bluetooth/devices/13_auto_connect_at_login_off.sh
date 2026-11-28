#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 13_auto_connect_at_login_off.sh — stop connecting devices by themselves at login
#
# What for    undo devices/12_auto_connect_at_login_on.sh — connect by hand: devices/02_connect_device.sh
# How         bash app_util/bluetooth/devices/13_auto_connect_at_login_off.sh  (no sudo)
# Safe        twice: nothing there → "nothing to do"
# Test        bash app_util/bluetooth/devices/test_devices.sh         (fakes only)
# Story       PCMAKER-69 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
AUTOSTART_FILE="$HOME/.config/autostart/pc-maker-bluetooth-connect.desktop"
source "$(cd "$(dirname "$0")" && pwd)/../lib/bluetooth_common.sh"
bt_start "$@"
if [ -f "$AUTOSTART_FILE" ]; then rm "$AUTOSTART_FILE"; bt_say ok "✓ auto-connect at login is off"
else bt_say ok "✓ nothing to do — auto-connect at login was not on"; fi
