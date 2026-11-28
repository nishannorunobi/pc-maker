#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 03_receive_files_off.sh — stop receiving files from the phone
#
# What for    undo files/02_receive_files_on.sh — the files already received stay in ~/Downloads/Bluetooth
# How         bash app_util/bluetooth/files/03_receive_files_off.sh   (no sudo)
# Safe        twice: not on → "nothing to do"
# Test        bash app_util/bluetooth/files/test_files.sh             (fakes only)
# Story       PCMAKER-93 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
RECEIVE_DIR="$HOME/Downloads/Bluetooth"
PID_FILE="$HOME/.cache/pc-maker/bluetooth_obexd.pid"
source "$(cd "$(dirname "$0")" && pwd)/../lib/bluetooth_common.sh"
source "$(cd "$(dirname "$0")" && pwd)/../lib/devices_common.sh"
bt_start "$@"
bt_environment

if [ -f "$PID_FILE" ] && [ -d "/proc/$(cat "$PID_FILE")" ]; then
    kill "$(cat "$PID_FILE")" && rm -f "$PID_FILE" && bt_say ok "✓ no longer receiving files"
else
    rm -f "$PID_FILE"; bt_say ok "✓ nothing to do — receiving was not on"
fi
