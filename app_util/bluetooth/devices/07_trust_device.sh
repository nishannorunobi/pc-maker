#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 07_trust_device.sh — trust a device
#
# What for    a trusted device connects by itself, without being asked
# How         bash app_util/bluetooth/devices/07_trust_device.sh   (no sudo)
# Safe        only the devices that are not trusted yet are listed · none → says so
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
for line in "${PICK_LINES[@]}"; do bt_info "${line%%|*}"; [ "$INFO_TRUSTED" = "no" ] && mine+=("$line"); done
PICK_LINES=("${mine[@]}")
bt_pick_or_stop "Devices to trust" "nothing to do — no device to trust"
bt_run_live bluetoothctl trust "$PICK_MAC"
bt_info "$PICK_MAC"
[ "$INFO_TRUSTED" = "yes" ] && bt_say ok "✓ trusted: $PICK_NAME" || { bt_say fail "✗ not trusted: $PICK_NAME"; exit 1; }
