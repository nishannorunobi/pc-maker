#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 08_untrust_device.sh — untrust a device
#
# What for    it has to be connected by hand (devices/02_connect_device.sh)
# How         bash app_util/bluetooth/devices/08_untrust_device.sh   (no sudo)
# Safe        only the devices that are not untrusted yet are listed · none → says so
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
for line in "${PICK_LINES[@]}"; do bt_info "${line%%|*}"; [ "$INFO_TRUSTED" = "yes" ] && mine+=("$line"); done
PICK_LINES=("${mine[@]}")
bt_pick_or_stop "Devices to untrust" "nothing to do — no device to untrust"
bt_run_live bluetoothctl untrust "$PICK_MAC"
bt_info "$PICK_MAC"
[ "$INFO_TRUSTED" = "no" ] && bt_say ok "✓ untrusted: $PICK_NAME" || { bt_say fail "✗ not untrusted: $PICK_NAME"; exit 1; }
