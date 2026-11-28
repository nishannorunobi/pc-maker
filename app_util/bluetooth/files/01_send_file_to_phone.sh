#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 01_send_file_to_phone.sh — send a file to your phone over Bluetooth
#
# What for    the file's path is asked in the run (drag the file into the terminal) · the phone must be paired (devices/01_pair_device.sh) and accept it
# How         bash app_util/bluetooth/files/01_send_file_to_phone.sh   (no sudo)
# Safe        nothing is sent until the phone accepts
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

bt_ready_or_stop
bt_ask "which file? (drag it into this window, then Enter):"
file="${ANSWER#file://}"; file="${file%\'}"; file="${file#\'}"; file="${file%\"}"; file="${file#\"}"; file="${file%"${file##*[![:space:]]}"}"
[ -f "$file" ] || { bt_say fail "✗ no such file: $file"; exit 1; }
bt_known_devices paired phone
[ ${#PICK_LINES[@]} -gt 0 ] || bt_known_devices paired any
bt_pick_or_stop "Send to" "no paired phone — pair it first: bash app_util/bluetooth/devices/01_pair_device.sh"
bt_say info "accept the file on the phone now"
if bt_have blueman-sendto; then bt_run_live blueman-sendto -d "$PICK_MAC" "$file"
elif bt_have bluetooth-sendto; then bt_run_live bluetooth-sendto --device="$PICK_MAC" "$file"
else bt_say fail "✗ no send tool (blueman-sendto / bluetooth-sendto) — install: bash app_util/bluetooth/setup/01_install_bluetooth.sh"; exit 1; fi
rc=$?
[ $rc = 0 ] && bt_say ok "✓ sent $(basename "$file") → $PICK_NAME" || bt_say fail "✗ not sent (shown above) — did the phone accept it?"
exit $rc
