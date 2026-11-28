#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 10_unblock_device.sh — unblock a device
#
# What for    undo a block — then pair or connect it again
# How         bash app_util/bluetooth/devices/10_unblock_device.sh   (no sudo)
# Safe        only the devices that are not unblocked yet are listed · none → says so
# Test        bash app_util/bluetooth/devices/test_devices.sh         (fakes only)
# Story       PCMAKER-69 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
source "$(cd "$(dirname "$0")" && pwd)/../lib/bluetooth_common.sh"
source "$(cd "$(dirname "$0")" && pwd)/../lib/devices_common.sh"
bt_start "$@"
bt_environment
bt_ready_or_stop

bt_known_devices any any
mine=()
for line in "${PICK_LINES[@]}"; do bt_info "${line%%|*}"; [ "$INFO_BLOCKED" = "yes" ] && mine+=("$line"); done
PICK_LINES=("${mine[@]}")
bt_pick_or_stop "Devices to unblock" "nothing to do — no device to unblock"
bt_run_live bluetoothctl unblock "$PICK_MAC"
bt_info "$PICK_MAC"
[ "$INFO_BLOCKED" = "no" ] && bt_say ok "✓ unblocked: $PICK_NAME" || { bt_say fail "✗ not unblocked: $PICK_NAME"; exit 1; }
