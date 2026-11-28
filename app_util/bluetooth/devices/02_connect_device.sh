#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 02_connect_device.sh — connect your saved Bluetooth device (the daily one)
#
# What for    headphones on → this script → connected. One saved device → connects it straight away;
#             several → a numbered list, you type the number
# How         bash app_util/bluetooth/devices/02_connect_device.sh       (no sudo)
# Safe        already connected → says so, nothing done
# Login       devices/12_auto_connect_at_login_on.sh runs it at every login with BT_CONNECT_ALL=1:
#             waits for the adapter, then connects every saved device — nothing asked
# Errors      exit 1 = no saved device (→ 01_pair_device.sh) · Bluetooth not ready (→ check/02_fix_bluetooth.sh) ·
#             not connected (the screen says what to try)
# Test        bash app_util/bluetooth/devices/test_devices.sh            (fakes only)
# Story       PCMAKER-29 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
source "$(cd "$(dirname "$0")" && pwd)/../lib/bluetooth_common.sh"
source "$(cd "$(dirname "$0")" && pwd)/../lib/devices_common.sh"
bt_start "$@"

bt_environment
if [ "${BT_CONNECT_ALL:-}" = "1" ]; then                  # at login: no one to answer — connect them all
    bt_wait_adapter || true
    bt_ready_or_stop
    bt_saved_devices any
    [ ${#PICK_LINES[@]} -gt 0 ] || { bt_say info "no saved device — nothing to connect"; exit 0; }
    rc=0
    for line in "${PICK_LINES[@]}"; do bt_title "Connect: ${line#*|}"; bt_connect "${line%%|*}" || rc=1; done
    exit $rc
fi
bt_ready_or_stop
bt_saved_devices any
bt_pick_or_stop "Saved devices" "no saved device yet — pair it once: bash app_util/bluetooth/devices/01_pair_device.sh"
bt_title "Connect: $PICK_NAME"
bt_connect "$PICK_MAC"
