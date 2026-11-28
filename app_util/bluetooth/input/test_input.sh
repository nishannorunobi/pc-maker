#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# test_input.sh — auto tests of app_util/bluetooth/input/ (keyboard + mouse)
#
# Checks      K1 pair: only the keyboard + mouse listed (headphones not) · pick 2 → mouse paired with the
#             KeyboardDisplay agent · saved as input · K2 nothing but headphones around → none found ·
#             K3 connect: the saved input device, not the saved headphones · K4 forget yes · K5 scripts
# How         bash app_util/bluetooth/input/test_input.sh
# Safe        a fake PC with fake devices — nothing is paired on this PC
# Story       PCMAKER-85 · test item PCMAKER-88
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
source "$HERE/../lib/bluetooth_common.sh"
source "$HERE/../lib/fake_pc.sh"
bt_start "$@"
has() { [[ "$FAKE_OUT" == *"$1"* ]]; }
r() { "$@"; echo $?; }
SONY="AA:BB:CC:11:22:33"; KEYS="11:22:33:44:55:01"; MOUSE="11:22:33:44:55:02"
ALL=(service=enabled active=1 "nearby=$SONY|Sony WH-1000XM4|audio-headset;$KEYS|Logi K380|input-keyboard;$MOUSE|MX Anywhere|input-mouse")
new() { fake_pc_new "$@"; FAKE_ENV=(BT_DEVICES_CONF="$FAKE/devices.conf" BT_SCAN_SECONDS=0); }
t_start "test_input — app_util/bluetooth/input/ on a fake PC"

new "${ALL[@]}"; FAKE_INPUT="\n2\n"; fake_run "$HERE/01_pair_keyboard_mouse.sh"
t_check "K1 pair: keyboard + mouse listed (not the headphones) · 2 → MX paired with KeyboardDisplay · saved as input" \
    "$(r eval '[ $FAKE_RC = 0 ] && has "Logi K380" && ! grep -q "Sony" <<< "$(sed -n "/Devices found/,/which one/p" <<< "$FAKE_OUT")" && fake_called "bluetoothctl --agent KeyboardDisplay pair $MOUSE" && grep -qF "MX Anywhere | $MOUSE | input" "$FAKE/devices.conf"')"; fake_cleanup

new service=enabled active=1 "nearby=$SONY|Sony WH-1000XM4|audio-headset"; FAKE_INPUT="\n1\n"; fake_run "$HERE/01_pair_keyboard_mouse.sh"
t_check "K2 pair: only headphones around → 'no device found' · exit 1" "$(r eval '[ $FAKE_RC = 1 ] && has "no device found"')"; fake_cleanup

new "${ALL[@]}" "paired=$SONY $KEYS"; printf 'Sony | %s | audio\nLogi K380 | %s | input\n' "$SONY" "$KEYS" > "$FAKE/devices.conf"; fake_run "$HERE/02_connect_keyboard_mouse.sh"
t_check "K3 connect: the saved keyboard (not the saved headphones) · no question" \
    "$(r eval '[ $FAKE_RC = 0 ] && fake_called "bluetoothctl connect $KEYS" && ! fake_called "bluetoothctl connect $SONY" && ! has "which one"')"; fake_cleanup

new "${ALL[@]}" "paired=$SONY $KEYS"; printf 'Logi K380 | %s | input\n' "$KEYS" > "$FAKE/devices.conf"; FAKE_INPUT="yes\n"; fake_run "$HERE/03_forget_keyboard_mouse.sh"
t_check "K4 forget: the one paired keyboard · yes → removed + devices.conf line gone · headphones kept" \
    "$(r eval '[ $FAKE_RC = 0 ] && fake_called "bluetoothctl remove $KEYS" && ! grep -q "$KEYS" "$FAKE/devices.conf" && ! fake_called "bluetoothctl remove $SONY"')"; fake_cleanup

t_scripts_ok "$HERE" "K5"
t_done
