#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 02_receive_files_on.sh — receive files from your phone — saved by themselves into ~/Downloads/Bluetooth
#
# What for    share a photo / file from the phone over Bluetooth to this PC: no question on the PC, the file just lands in the folder (until files/03_receive_files_off.sh)
# How         bash app_util/bluetooth/files/02_receive_files_on.sh   (no sudo)
# Safe        twice: already on → "nothing to do" · its messages → logs/…/files/obexd.log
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
if [ -f "$PID_FILE" ] && [ -d "/proc/$(cat "$PID_FILE")" ]; then bt_say ok "✓ nothing to do — already receiving into $RECEIVE_DIR"; exit 0; fi
obexd=""
for o in "$(command -v obexd)" "$BT_ROOT/usr/libexec/bluetooth/obexd" "$BT_ROOT/usr/lib/bluetooth/obexd"; do [ -n "$o" ] && [ -x "$o" ] && { obexd="$o"; break; }; done
[ -n "$obexd" ] || { bt_say fail "✗ obexd (the Bluetooth file service) not found — install: bash app_util/bluetooth/setup/01_install_bluetooth.sh"; exit 1; }
mkdir -p "$RECEIVE_DIR" "$(dirname "$PID_FILE")"
bt_have systemctl && bt_run systemctl --user stop obex            # the desktop's own file service would ask on every file
log="$BT_LOG_DIR/app_util/bluetooth/files/obexd.log"; mkdir -p "$(dirname "$log")"
setsid "$obexd" --root="$RECEIVE_DIR" --auto-accept --nodetach >> "$log" 2>&1 < /dev/null &
echo $! > "$PID_FILE"
sleep 1
if [ -d "/proc/$(cat "$PID_FILE")" ]; then bt_say ok "✓ receiving — files from the phone go to $RECEIVE_DIR · off: files/03_receive_files_off.sh"
else bt_say fail "✗ obexd stopped at once — its messages: $log"; tail -n 5 "$log"; exit 1; fi
