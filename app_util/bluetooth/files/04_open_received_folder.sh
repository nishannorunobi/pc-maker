#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 04_open_received_folder.sh — open the folder with the files received from the phone
#
# What for    ~/Downloads/Bluetooth in the file manager (and its path, to use in the terminal)
# How         bash app_util/bluetooth/files/04_open_received_folder.sh   (no sudo)
# Safe        changes nothing (makes the folder when missing)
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

mkdir -p "$RECEIVE_DIR"
bt_say info "folder: $RECEIVE_DIR ($(ls -1 "$RECEIVE_DIR" | wc -l) file(s))"
if bt_have xdg-open; then
    log="$BT_LOG_DIR/app_util/bluetooth/files/xdg-open.log"; mkdir -p "$(dirname "$log")"
    setsid xdg-open "$RECEIVE_DIR" >> "$log" 2>&1 < /dev/null &
    bt_say ok "✓ opened"
fi
