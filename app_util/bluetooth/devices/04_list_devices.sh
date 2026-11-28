#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 04_list_devices.sh — every device this PC knows: paired · connected · trusted · blocked · battery (looks only)
#
# What for    one table of your devices — which is connected now, which is saved in devices.conf
# How         bash app_util/bluetooth/devices/04_list_devices.sh   (no sudo)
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

bt_known_devices any any
bt_title "Devices this PC knows (${#PICK_LINES[@]})"
printf '  %s%-26s %-17s %-6s %-9s %-9s %-7s %-7s %-7s%s\n' "$BOLD" name address kind paired connected trusted blocked battery "$OFF"
for line in "${PICK_LINES[@]}"; do
    mac="${line%%|*}"; bt_info "$mac"
    saved=""; [ -f "$BT_DEVICES_CONF" ] && grep -qF "| $mac |" "$BT_DEVICES_CONF" && saved=" ★"
    printf '  %-26s %-17s %-6s %-9s %-9s %-7s %-7s %-7s\n' "${INFO_NAME:-${line#*|}}$saved" "$mac" "$INFO_KIND" "$INFO_PAIRED" "$INFO_CONNECTED" "$INFO_TRUSTED" "$INFO_BLOCKED" "${INFO_BATTERY:+$INFO_BATTERY%}"
done
[ ${#PICK_LINES[@]} -gt 0 ] && bt_say info "★ = saved in devices/devices.conf (02_connect_device.sh connects it)" || bt_say warn "⚠ no device known yet — pair one: bash app_util/bluetooth/devices/01_pair_device.sh"
