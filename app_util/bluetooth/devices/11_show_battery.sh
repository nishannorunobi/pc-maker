#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 11_show_battery.sh — battery level of the connected devices (looks only)
#
# What for    headphones / mouse / keyboard that report their battery over Bluetooth
# How         bash app_util/bluetooth/devices/11_show_battery.sh   (no sudo)
# Safe        changes nothing · a device that reports nothing → says so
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
[ ${#PICK_LINES[@]} -gt 0 ] || { bt_say warn "⚠ no device is connected — connect: bash app_util/bluetooth/devices/02_connect_device.sh"; exit 0; }
bt_title "Battery"
for line in "${PICK_LINES[@]}"; do
    bt_info "${line%%|*}"
    printf '  %-30s %s\n' "${INFO_NAME:-${line#*|}}" "$( [ -n "$INFO_BATTERY" ] && echo "$INFO_BATTERY %" || echo "not reported by this device")"
done
