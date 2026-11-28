#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 01_pair_device.sh — pair + connect a Bluetooth device (headphones …) from the terminal, no window
#
# What for    a new device: scan → numbered list → you type its number → pair → trust → connect →
#             saved in devices/devices.conf, so 02_connect_device.sh reconnects it any day
# How         bash app_util/bluetooth/devices/01_pair_device.sh          (no sudo)
#             1. put the device in pairing mode (headphones: hold power until the light flashes)
#             2. press Enter · 3. type the number of your device
# Safe        twice: an already paired device → pairing skipped, trust + connect only · same line in devices.conf
# Errors      exit 1 = Bluetooth not ready (→ check/02_fix_bluetooth.sh) · nothing found · not connected
#             (the screen says what to try)
# Values      SCAN_SECONDS — how long to look for devices
# Test        bash app_util/bluetooth/devices/test_devices.sh            (fakes only)
# Story       PCMAKER-29 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
SCAN_SECONDS=15
BT_SCAN_SECONDS="${BT_SCAN_SECONDS:-$SCAN_SECONDS}"

source "$(cd "$(dirname "$0")" && pwd)/../lib/bluetooth_common.sh"
source "$(cd "$(dirname "$0")" && pwd)/../lib/devices_common.sh"
bt_start "$@"

bt_environment
bt_pair_flow any NoInputNoOutput "Pair a Bluetooth device"
