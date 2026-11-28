#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 03_forget_keyboard_mouse.sh — forget (unpair) a keyboard or mouse
#
# What for    a keyboard/mouse that stopped working or that you gave away — then pair it fresh with input/01_pair_keyboard_mouse.sh
# How         bash app_util/bluetooth/input/03_forget_keyboard_mouse.sh   (no sudo)
# Safe        asks you to type yes · its devices.conf line goes too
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
bt_known_devices paired input
bt_pick_or_stop "Paired keyboards / mice" "nothing to do — no paired keyboard or mouse"
bt_confirm "$PICK_NAME will be forgotten — to use it again, pair it again"
bt_run_live bluetoothctl remove "$PICK_MAC"
bt_forget_saved "$PICK_MAC"
bt_info "$PICK_MAC" && { bt_say fail "✗ still known: $PICK_NAME"; exit 1; }
bt_say ok "✓ forgotten: $PICK_NAME"
