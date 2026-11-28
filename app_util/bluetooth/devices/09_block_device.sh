#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 09_block_device.sh — block a device
#
# What for    a blocked device can never connect (a neighbour's speaker that keeps connecting)
# How         bash app_util/bluetooth/devices/09_block_device.sh   (no sudo)
# Safe        only the devices that are not blocked yet are listed · none → says so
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
for line in "${PICK_LINES[@]}"; do bt_info "${line%%|*}"; [ "$INFO_BLOCKED" = "no" ] && mine+=("$line"); done
PICK_LINES=("${mine[@]}")
bt_pick_or_stop "Devices to block" "nothing to do — no device to block"
bt_run_live bluetoothctl block "$PICK_MAC"
bt_info "$PICK_MAC"
[ "$INFO_BLOCKED" = "yes" ] && bt_say ok "✓ blocked: $PICK_NAME" || { bt_say fail "✗ not blocked: $PICK_NAME"; exit 1; }
