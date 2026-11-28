#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 03_scan_devices.sh — look for Bluetooth devices nearby (looks only, pairs nothing)
#
# What for    what is around: name · address · kind · paired? — to pair one: devices/01_pair_device.sh
# How         bash app_util/bluetooth/devices/03_scan_devices.sh   (no sudo)
# Safe        changes nothing
# Test        bash app_util/bluetooth/devices/test_devices.sh         (fakes only)
# Story       PCMAKER-69 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
source "$(cd "$(dirname "$0")" && pwd)/../lib/bluetooth_common.sh"
source "$(cd "$(dirname "$0")" && pwd)/../lib/devices_common.sh"
bt_start "$@"
bt_environment
bt_ready_or_stop

SCAN_SECONDS=15; BT_SCAN_SECONDS="${BT_SCAN_SECONDS:-$SCAN_SECONDS}"
bt_title "Looking for devices (${BT_SCAN_SECONDS} s)"
bt_run_live bluetoothctl --timeout "$BT_SCAN_SECONDS" scan on
bt_known_devices any any
bt_title "Devices seen (${#PICK_LINES[@]})"
for line in "${PICK_LINES[@]}"; do
    bt_info "${line%%|*}"
    printf '  %-30s %s%-17s%s %-6s %s\n' "${line#*|}" "$DIM" "${line%%|*}" "$OFF" "$INFO_KIND" "$( [ "$INFO_PAIRED" = yes ] && echo paired || echo "")"
done
[ ${#PICK_LINES[@]} -gt 0 ] || bt_say warn "⚠ nothing seen — devices in pairing mode and close by?"
