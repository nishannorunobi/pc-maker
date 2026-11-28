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
SCAN_SECONDS="${BT_SCAN_SECONDS:-15}"

source "$(cd "$(dirname "$0")" && pwd)/../lib/bluetooth_common.sh"
source "$(cd "$(dirname "$0")" && pwd)/devices.sh"
bt_start "$@"

bt_environment
bt_ready_or_stop

bt_title "Pair a Bluetooth device"
bt_say info "put the device in pairing mode now (headphones: hold the power button until the light flashes)"
printf '  then press Enter '; read -r _ || true; echo

bt_title "Looking for devices (${SCAN_SECONDS} s)"
bt_run_live bluetoothctl --timeout "$SCAN_SECONDS" scan on

bt_run bluetoothctl devices
PICK_LINES=()
while read -r word mac name; do
    [ "$word" = "Device" ] && [ -n "$mac" ] && PICK_LINES+=("$mac|${name:-$mac}")
done <<< "$BT_OUT"
if [ ${#PICK_LINES[@]} = 0 ]; then
    bt_say fail "✗ no device found — is it in pairing mode and close by? run this script again"
    exit 1
fi
bt_pick "Devices found"

bt_title "Pair · trust · connect: $PICK_NAME"
bt_info "$PICK_MAC"
if [ "$INFO_PAIRED" = "yes" ]; then
    bt_say ok "✓ already paired — pairing skipped"
else
    bt_run_live_retry bluetoothctl --agent NoInputNoOutput pair "$PICK_MAC"
    bt_info "$PICK_MAC"
    if [ "$INFO_PAIRED" != "yes" ]; then
        bt_say fail "✗ pairing failed — pairing mode still on? (it switches off after a minute) → run this script again"
        exit 1
    fi
    bt_say ok "✓ paired"
fi
[ "$INFO_TRUSTED" = "yes" ] || bt_run_live bluetoothctl trust "$PICK_MAC"
bt_save_device "${INFO_NAME:-$PICK_NAME}" "$PICK_MAC" "${INFO_ICON:-unknown}"
bt_connect "$PICK_MAC"
