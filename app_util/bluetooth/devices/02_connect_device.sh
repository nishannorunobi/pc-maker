#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 02_connect_device.sh — connect your saved Bluetooth device (the daily one)
#
# What for    headphones on → this script → connected. One saved device → connects it straight away;
#             several → a numbered list, you type the number
# How         bash app_util/bluetooth/devices/02_connect_device.sh       (no sudo)
# Safe        already connected → says so, nothing done
# Errors      exit 1 = no saved device (→ 01_pair_device.sh) · Bluetooth not ready (→ check/02_fix_bluetooth.sh) ·
#             not connected (the screen says what to try)
# Test        bash app_util/bluetooth/devices/test_devices.sh            (fakes only)
# Story       PCMAKER-29 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
source "$(cd "$(dirname "$0")" && pwd)/../lib/bluetooth_common.sh"
source "$(cd "$(dirname "$0")" && pwd)/devices.sh"
bt_start "$@"

bt_environment
bt_ready_or_stop

PICK_LINES=()
if [ -f "$BT_DEVICES_CONF" ]; then
    while IFS='|' read -r name mac kind; do
        [[ "$name" =~ ^[[:space:]]*(#|$) ]] && continue
        mac="${mac//[[:space:]]/}"; name="${name%"${name##*[![:space:]]}"}"
        [ -n "$mac" ] && PICK_LINES+=("$mac|$name")
    done < "$BT_DEVICES_CONF"
fi
if [ ${#PICK_LINES[@]} = 0 ]; then
    bt_say fail "✗ no saved device yet — pair it once: bash app_util/bluetooth/devices/01_pair_device.sh"
    exit 1
fi
if [ ${#PICK_LINES[@]} = 1 ]; then
    PICK_MAC="${PICK_LINES[0]%%|*}"; PICK_NAME="${PICK_LINES[0]#*|}"
else
    bt_pick "Saved devices"
fi

bt_title "Connect: $PICK_NAME"
bt_connect "$PICK_MAC"
