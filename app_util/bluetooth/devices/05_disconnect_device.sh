#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 05_disconnect_device.sh — disconnect a connected device (it stays paired)
#
# What for    headphones to the phone now, a mouse you don't use — connect again: devices/02_connect_device.sh
# How         bash app_util/bluetooth/devices/05_disconnect_device.sh   (no sudo)
# Safe        nothing connected → says so
# Test        bash app_util/bluetooth/devices/test_devices.sh         (fakes only)
# Story       PCMAKER-69 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
source "$(cd "$(dirname "$0")" && pwd)/../lib/bluetooth_common.sh"
source "$(cd "$(dirname "$0")" && pwd)/../lib/devices_common.sh"
bt_start "$@"
bt_environment
bt_ready_or_stop

bt_known_devices connected any
bt_pick_or_stop "Connected devices" "nothing to do — no device is connected"
bt_run_live bluetoothctl disconnect "$PICK_MAC"
bt_info "$PICK_MAC"
[ "$INFO_CONNECTED" = no ] && bt_say ok "✓ disconnected: $PICK_NAME (still paired)" || { bt_say fail "✗ still connected: $PICK_NAME"; exit 1; }
