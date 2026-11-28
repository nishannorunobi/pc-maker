#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 04_show_bluetooth_version.sh — bluez · kernel · adapter · driver · package versions (looks only)
#
# What for    what this PC runs — to compare two PCs or to tell Claude
# How         bash app_util/bluetooth/check/04_show_bluetooth_version.sh   (no sudo)
# Story       PCMAKER-21 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
source "$(cd "$(dirname "$0")" && pwd)/../lib/bluetooth_common.sh"
bt_start "$@"

bt_environment
bt_title "Bluetooth versions on this PC"
item() { printf '  %s%-28s%s %s\n' "$BOLD" "$1" "$OFF" "$2"; }

adapters=""; driver="unknown"
for d in "$BT_ROOT"/sys/class/bluetooth/hci*; do
    [ -e "$d" ] || continue
    adapters+="${adapters:+, }$(basename "$d")"
    [ "$driver" = "unknown" ] && [ -e "$d/device/driver" ] && driver="$(basename "$(readlink -f "$d/device/driver")")"
done
item environment "$(bt_env_line)"
bt_run bluetoothctl --version; item bluetoothctl "$BT_OUT"
bt_run uname -r;               item kernel "$BT_OUT"
item adapter "${adapters:-none}"
item driver "$driver"
for name in bluez blueman audio; do
    pkg="$(bt_package "$name")"
    item "$pkg" "$(bt_package_version "$pkg")"
done
