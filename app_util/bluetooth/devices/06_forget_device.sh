#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 06_forget_device.sh — forget (unpair) a device — it must be paired again to be used
#
# What for    a device you gave away, or one that misbehaves: forget it, then pair it fresh with devices/01_pair_device.sh
# How         bash app_util/bluetooth/devices/06_forget_device.sh   (no sudo)
# Safe        asks you to type yes · removes its devices.conf line too
# Test        bash app_util/bluetooth/devices/test_devices.sh         (fakes only)
# Story       PCMAKER-69 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
source "$(cd "$(dirname "$0")" && pwd)/../lib/bluetooth_common.sh"
source "$(cd "$(dirname "$0")" && pwd)/../lib/devices_common.sh"
bt_start "$@"
bt_environment
bt_ready_or_stop

bt_known_devices paired any
bt_pick_or_stop "Paired devices" "nothing to do — no paired device"
bt_confirm "$PICK_NAME will be forgotten — to use it again, pair it again"
bt_run_live bluetoothctl remove "$PICK_MAC"
bt_forget_saved "$PICK_MAC"
bt_info "$PICK_MAC" && { bt_say fail "✗ still known: $PICK_NAME"; exit 1; }
bt_say ok "✓ forgotten: $PICK_NAME"
