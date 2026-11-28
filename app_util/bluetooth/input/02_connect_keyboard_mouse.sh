#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 02_connect_keyboard_mouse.sh — connect your saved keyboard / mouse
#
# What for    keyboard or mouse woke up but does not work: connect it — one saved → straight away, several → pick
# How         bash app_util/bluetooth/input/02_connect_keyboard_mouse.sh   (no sudo)
# Safe        already connected → says so
# Test        bash app_util/bluetooth/input/test_input.sh             (fakes only)
# Story       PCMAKER-85 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
SCAN_SECONDS=15; BT_SCAN_SECONDS="${BT_SCAN_SECONDS:-$SCAN_SECONDS}"
source "$(cd "$(dirname "$0")" && pwd)/../lib/bluetooth_common.sh"
source "$(cd "$(dirname "$0")" && pwd)/../lib/devices_common.sh"
bt_start "$@"
bt_environment

bt_ready_or_stop
bt_saved_devices input
bt_pick_or_stop "Saved keyboards / mice" "no saved keyboard or mouse — pair one: bash app_util/bluetooth/input/01_pair_keyboard_mouse.sh"
bt_title "Connect: $PICK_NAME"
bt_connect "$PICK_MAC"
