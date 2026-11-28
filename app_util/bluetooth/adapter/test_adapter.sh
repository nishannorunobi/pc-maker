#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# test_adapter.sh — auto tests of app_util/bluetooth/adapter/
#
# Checks      A1 info (looks only) · A2 rename + empty/same → nothing · A3 discoverable on/off + twice ·
#             A4 pairable off/on · A5 reload driver · A6 reset (hciconfig · btmgmt when no hciconfig) ·
#             A7 one adapter → nothing to choose · A8 two → pick 2 → hci1 on, hci0 off · A9 not ready · A10 scripts
# How         bash app_util/bluetooth/adapter/test_adapter.sh
# Safe        a fake PC — the real adapter and driver are never touched
# Story       PCMAKER-61 · test item PCMAKER-64
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
source "$HERE/../lib/bluetooth_common.sh"
source "$HERE/../lib/fake_pc.sh"
bt_start "$@"
has() { [[ "$FAKE_OUT" == *"$1"* ]]; }
r() { "$@"; echo $?; }
changed() { grep -qE '^(sudo|bluetoothctl (system-alias|discoverable|pairable|power))' "$FAKE/calls.log"; }
ON=(service=enabled active=1)
t_start "test_adapter — app_util/bluetooth/adapter/ on a fake PC"

fake_pc_new "${ON[@]}"; fake_run "$HERE/01_adapter_info.sh"
t_check "A1 info: address · alias · powered · hci0 · list — changes nothing" "$(r eval '[ $FAKE_RC = 0 ] && has AA:BB:CC:DD:EE:FF && has fake-pc && has hci0 && ! changed')"; fake_cleanup

fake_pc_new "${ON[@]}"; FAKE_INPUT="office-pc\n"; fake_run "$HERE/02_rename_adapter.sh"; a=$FAKE_RC; FAKE_INPUT="\n"; fake_run "$HERE/02_rename_adapter.sh"
t_check "A2 rename → bluetoothctl system-alias office-pc · empty answer → nothing changed" \
    "$(r eval '[ $a = 0 ] && fake_called "bluetoothctl system-alias office-pc" && has "nothing changed" && [ "$(grep -c system-alias "$FAKE/calls.log")" = 1 ]')"; fake_cleanup

fake_pc_new "${ON[@]}"; fake_run "$HERE/03_discoverable_on.sh"; fake_run "$HERE/03_discoverable_on.sh"; b="$FAKE_OUT"; fake_run "$HERE/04_discoverable_off.sh"
t_check "A3 discoverable on → bluetoothctl discoverable on · twice → nothing · off → discoverable off" \
    "$(r eval 'fake_called "bluetoothctl discoverable on" && [[ "$b" == *"nothing to do"* ]] && fake_called "bluetoothctl discoverable off"')"; fake_cleanup

fake_pc_new "${ON[@]}"; fake_run "$HERE/05_pairable_on.sh"; a="$FAKE_OUT"; fake_run "$HERE/06_pairable_off.sh"
t_check "A4 pairable on (already) → nothing to do · off → bluetoothctl pairable off" "$(r eval '[[ "$a" == *"nothing to do"* ]] && fake_called "bluetoothctl pairable off"')"; fake_cleanup

fake_pc_new "${ON[@]}"; fake_run "$HERE/07_reload_driver.sh"
t_check "A5 reload driver → sudo modprobe -r btusb · modprobe btusb · adapter on" \
    "$(r eval '[ $FAKE_RC = 0 ] && fake_called "sudo modprobe -r btusb" && fake_called "sudo modprobe btusb" && has "driver reloaded"')"; fake_cleanup

fake_pc_new "${ON[@]}"; fake_run "$HERE/08_reset_adapter.sh"; a=$FAKE_RC; c1="$(fake_calls)"; rm "$FAKE/bin/hciconfig"; fake_run "$HERE/08_reset_adapter.sh"
t_check "A6 reset → sudo hciconfig hci0 reset · no hciconfig → btmgmt power off + on" \
    "$(r eval '[ $a = 0 ] && [[ "$c1" == *"hciconfig hci0 reset"* ]] && fake_called "sudo btmgmt --index 0 power off" && fake_called "sudo btmgmt --index 0 power on"')"; fake_cleanup

fake_pc_new "${ON[@]}"; fake_run "$HERE/09_use_adapter.sh"
t_check "A7 one adapter → nothing to choose · no sudo" "$(r eval '[ $FAKE_RC = 0 ] && has "nothing to choose" && ! grep -q "^sudo" "$FAKE/calls.log"')"; fake_cleanup

fake_pc_new "${ON[@]}"; mkdir -p "$FAKE/root/sys/class/bluetooth/hci1"; FAKE_INPUT="2\n"; fake_run "$HERE/09_use_adapter.sh"
t_check "A8 two adapters → you type 2 → btmgmt hci1 power on · hci0 power off" \
    "$(r eval '[ $FAKE_RC = 0 ] && fake_called "sudo btmgmt --index 1 power on" && fake_called "sudo btmgmt --index 0 power off" && has "00:11:22:33:44:51"')"; fake_cleanup

fake_pc_new; FAKE_INPUT="x\n"; fake_run "$HERE/02_rename_adapter.sh"
t_check "A9 Bluetooth not ready → 'check/02_fix_bluetooth.sh first' · exit 1" "$(r eval '[ $FAKE_RC = 1 ] && has 02_fix_bluetooth.sh')"; fake_cleanup

t_scripts_ok "$HERE" "A10"
t_done
