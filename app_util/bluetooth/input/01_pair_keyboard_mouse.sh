#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 01_pair_keyboard_mouse.sh — pair + connect a Bluetooth keyboard or mouse
#
# What for    only keyboards / mice / trackpads are listed; a keyboard may show a code — type it ON THE KEYBOARD + Enter (agent KeyboardDisplay)
# How         bash app_util/bluetooth/input/01_pair_keyboard_mouse.sh   (no sudo)
# Safe        already paired → pairing skipped · saved in devices.conf (kind input)
# Test        bash app_util/bluetooth/input/test_input.sh             (fakes only)
# Story       PCMAKER-85 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
SCAN_SECONDS=15; BT_SCAN_SECONDS="${BT_SCAN_SECONDS:-$SCAN_SECONDS}"
source "$(cd "$(dirname "$0")" && pwd)/../lib/bluetooth_common.sh"
source "$(cd "$(dirname "$0")" && pwd)/../lib/devices_common.sh"
bt_start "$@"
bt_environment

bt_pair_flow input KeyboardDisplay "Pair a keyboard or mouse"
