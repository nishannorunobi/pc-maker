#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 01_adapter_info.sh — everything about the Bluetooth adapter (looks only)
#
# What for    name others see · address · powered · discoverable · pairable · driver · every adapter of this PC
# How         bash app_util/bluetooth/adapter/01_adapter_info.sh   (no sudo)
# Safe        looks only, changes nothing
# Test        bash app_util/bluetooth/adapter/test_adapter.sh         (fakes only)
# Story       PCMAKER-61 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
source "$(cd "$(dirname "$0")" && pwd)/../lib/bluetooth_common.sh"
source "$(cd "$(dirname "$0")" && pwd)/../lib/devices_common.sh"
bt_start "$@"
bt_environment

bt_title "Bluetooth adapter"
bt_run bluetoothctl show; show="$BT_OUT"
val() { sed -n "s/^[[:space:]]*$1: //p" <<< "$show" | head -n 1; }
row() { printf '  %s%-16s%s %s\n' "$BOLD" "$1" "$OFF" "$2"; }
row "address" "$(sed -n 's/^Controller \([0-9A-F:]*\).*/\1/p' <<< "$show")"
row "name (alias)" "$(val Alias)"
row "powered" "$(val Powered)"; row "discoverable" "$(val Discoverable)"; row "pairable" "$(val Pairable)"
for d in "$BT_ROOT"/sys/class/bluetooth/hci*; do
    [ -e "$d" ] || continue
    drv="unknown"; [ -e "$d/device/driver" ] && drv="$(basename "$(readlink -f "$d/device/driver")")"
    row "$(basename "$d")" "driver $drv"
done
bt_title "All adapters (bluetoothctl list)"
bt_run bluetoothctl list; echo "$BT_OUT"
