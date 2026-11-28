#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# test_devices.sh — auto tests of app_util/bluetooth/devices/ (01_pair_device · 02_connect_device)
#
# Checks      D1 not ready → stop · D2 pick 2 → pair · trust · connect · saved · D3 nothing found ·
#             D4 3 wrong answers · D5 already paired → skipped, run twice → one line · D6 connect Busy →
#             retried · D7 connect fails → hints · D8 no saved device · D9 one saved → no question ·
#             D10 two saved → pick · D11 already connected · D12 --help · bash -n · numbered ·
#             D13 scan · D14 list · D15 disconnect · D16 forget (yes/no) · D17 trust/untrust · D18 block/unblock ·
#             D19 battery · D20 connect-all at login · D21 auto-connect on/off
# How         bash app_util/bluetooth/devices/test_devices.sh
# Safe        a fake PC (lib/fake_pc.sh) with a fake bluetoothctl and fake devices — no real device is
#             scanned, paired or connected; devices.conf is a temp file
# Errors      exit 1 = a test FAILs
# Story       PCMAKER-29 · test item PCMAKER-32
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
source "$HERE/../lib/bluetooth_common.sh"
source "$HERE/../lib/fake_pc.sh"
bt_start "$@"

PAIR="$HERE/01_pair_device.sh"; CONNECT="$HERE/02_connect_device.sh"
SONY="AA:BB:CC:11:22:33"; JBL="DD:EE:FF:44:55:66"
TWO=(service=enabled active=1 "nearby=$SONY|Sony WH-1000XM4|audio-headset;$JBL|JBL Flip 5|audio-card")
has() { [[ "$FAKE_OUT" == *"$1"* ]]; }
r() { "$@"; echo $?; }
new() { fake_pc_new "$@"; FAKE_ENV=(BT_DEVICES_CONF="$FAKE/devices.conf" BT_SCAN_SECONDS=0); }
conf() { [ -f "$FAKE/devices.conf" ] && cat "$FAKE/devices.conf"; }
pairs() { grep -c " pair " "$FAKE/calls.log"; }

t_start "test_devices — app_util/bluetooth/devices/ on a fake PC"

new "${TWO[@]/active=1/active=0}"; FAKE_INPUT="\n1\n"; fake_run "$PAIR"
t_check "D1 pair: Bluetooth not ready → '02_fix_bluetooth.sh first' · exit 1 · nothing scanned" \
    "$(r eval '[ $FAKE_RC = 1 ] && has 02_fix_bluetooth.sh && ! grep -q "scan\|pair" "$FAKE/calls.log"')"
fake_cleanup

new "${TWO[@]}"; FAKE_INPUT="\n2\n"; fake_run "$PAIR"
t_check "D2 pair: 2 found, you type 2 → JBL paired · trusted · connected · saved in devices.conf · exit 0" \
    "$(r eval '[ $FAKE_RC = 0 ] && fake_called "bluetoothctl --agent NoInputNoOutput pair $JBL" && fake_called "bluetoothctl trust $JBL" && fake_called "bluetoothctl connect $JBL" && conf | grep -qF "JBL Flip 5 | $JBL | audio" && has "play some sound" && ! grep -qE " (pair|connect) $SONY" "$FAKE/calls.log"')"
fake_cleanup

new service=enabled active=1; FAKE_INPUT="\n1\n"; fake_run "$PAIR"
t_check "D3 pair: nothing found → 'pairing mode … close by?' · exit 1" "$(r eval '[ $FAKE_RC = 1 ] && has "no device found"')"
fake_cleanup

new "${TWO[@]}"; FAKE_INPUT="\n9\nx\n0\n"; fake_run "$PAIR"
t_check "D4 pair: 3 wrong answers (9 · x · 0) → 'nothing chosen' · exit 1 · nothing paired" \
    "$(r eval '[ $FAKE_RC = 1 ] && has "nothing chosen" && [ "$(pairs)" = 0 ]')"
fake_cleanup

new "${TWO[@]}" "paired=$SONY"; FAKE_INPUT="\n1\n"; fake_run "$PAIR"; FAKE_INPUT="\n1\n"; fake_run "$PAIR"
t_check "D5 pair: already paired → pairing skipped · run twice → still one devices.conf line" \
    "$(r eval '[ $FAKE_RC = 0 ] && has "already paired" && [ "$(pairs)" = 0 ] && [ "$(conf | grep -c "$SONY")" = 1 ]')"
fake_cleanup

new "${TWO[@]}" connect_busy=2; FAKE_INPUT="\n1\n"; fake_run "$PAIR"
t_check "D6 connect: Busy twice → waits + tries again → connected" \
    "$(r eval '[ $FAKE_RC = 0 ] && [ "$(grep -c "^bluetoothctl connect" "$FAKE/calls.log")" = 3 ] && has "connected: Sony"')"
fake_cleanup

new "${TWO[@]}" connect_fail=1; FAKE_INPUT="\n1\n"; fake_run "$PAIR"
t_check "D7 connect fails → the error shown + 'headphones on · not on a phone' · exit 1" \
    "$(r eval '[ $FAKE_RC = 1 ] && has "page-timeout" && has "not connected to a phone"')"
fake_cleanup

new "${TWO[@]}"; fake_run "$CONNECT"
t_check "D8 connect: no saved device → 'pair it once: 01_pair_device.sh' · exit 1" "$(r eval '[ $FAKE_RC = 1 ] && has 01_pair_device.sh')"
fake_cleanup

new "${TWO[@]}" "paired=$SONY"; printf '# x\nSony WH-1000XM4 | %s | audio-headset\n' "$SONY" > "$FAKE/devices.conf"; fake_run "$CONNECT"
t_check "D9 connect: one saved → connects straight away (no question) · exit 0" \
    "$(r eval '[ $FAKE_RC = 0 ] && fake_called "bluetoothctl connect $SONY" && ! has "which one"')"
fake_cleanup

new "${TWO[@]}" "paired=$SONY $JBL"; printf 'Sony WH-1000XM4 | %s | audio-headset\nJBL Flip 5 | %s | audio-card\n' "$SONY" "$JBL" > "$FAKE/devices.conf"
FAKE_INPUT="2\n"; fake_run "$CONNECT"
t_check "D10 connect: two saved → numbered list · you type 2 → JBL connected" \
    "$(r eval '[ $FAKE_RC = 0 ] && has "which one" && fake_called "bluetoothctl connect $JBL" && ! fake_called "bluetoothctl connect $SONY"')"
fake_cleanup

new "${TWO[@]}" "paired=$SONY" "connected=$SONY"; printf 'Sony WH-1000XM4 | %s | audio-headset\n' "$SONY" > "$FAKE/devices.conf"; fake_run "$CONNECT"
t_check "D11 connect: already connected → says so · no connect call" \
    "$(r eval '[ $FAKE_RC = 0 ] && has "already connected" && ! grep -q "^bluetoothctl connect" "$FAKE/calls.log"')"
fake_cleanup

# ── story 2.7: scan · list · disconnect · forget · trust · block · battery · auto-connect ──────────
BOTH=("${TWO[@]}" "paired=$SONY $JBL" "connected=$SONY" "battery=$SONY=80")
new "${BOTH[@]}"; fake_run "$HERE/03_scan_devices.sh"
t_check "D13 scan → both devices seen, Sony 'paired' · nothing paired or connected" \
    "$(r eval '[ $FAKE_RC = 0 ] && has "JBL Flip 5" && has "Devices seen (2)" && ! grep -qE " (pair|connect) " "$FAKE/calls.log"')"; fake_cleanup

new "${BOTH[@]}"; printf 'Sony WH-1000XM4 | %s | audio\n' "$SONY" > "$FAKE/devices.conf"; fake_run "$HERE/04_list_devices.sh"
t_check "D14 list → table: Sony connected · 80% · ★ saved" "$(r eval '[ $FAKE_RC = 0 ] && has "Sony WH-1000XM4 ★" && has "80%" && has "Devices this PC knows (2)"')"; fake_cleanup

new "${BOTH[@]}"; fake_run "$HERE/05_disconnect_device.sh"; a=$FAKE_RC; fake_run "$HERE/05_disconnect_device.sh"
t_check "D15 disconnect: one connected → disconnected straight away · again → nothing connected" \
    "$(r eval '[ $a = 0 ] && fake_called "bluetoothctl disconnect $SONY" && has "no device is connected"')"; fake_cleanup

new "${BOTH[@]}"; printf 'Sony | %s | audio\nJBL | %s | audio\n' "$SONY" "$JBL" > "$FAKE/devices.conf"; FAKE_INPUT="2\nno\n"; fake_run "$HERE/06_forget_device.sh"; a="$FAKE_OUT"
FAKE_INPUT="2\nyes\n"; fake_run "$HERE/06_forget_device.sh"
t_check "D16 forget: pick 2 · 'no' → nothing changed · 'yes' → bluetoothctl remove JBL + its devices.conf line gone" \
    "$(r eval '[[ "$a" == *"nothing changed"* ]] && [ $FAKE_RC = 0 ] && fake_called "bluetoothctl remove $JBL" && ! grep -q "$JBL" "$FAKE/devices.conf" && grep -q "$SONY" "$FAKE/devices.conf"')"; fake_cleanup

new "${TWO[@]}" "paired=$SONY"; setf() { awk -F"|" -v OFS="|" -v m="$1" '$1 == m { $5 = "no" } 1' "$FAKE/state/devices" > "$FAKE/x" && cat "$FAKE/x" > "$FAKE/state/devices"; }; setf "$SONY"
FAKE_INPUT="1\n"; fake_run "$HERE/07_trust_device.sh"; a=$FAKE_RC; FAKE_INPUT="1\n"; fake_run "$HERE/08_untrust_device.sh"
t_check "D17 trust → bluetoothctl trust · untrust → bluetoothctl untrust" "$(r eval '[ $a = 0 ] && grep -q "^bluetoothctl trust " "$FAKE/calls.log" && grep -q "^bluetoothctl untrust " "$FAKE/calls.log"')"; fake_cleanup

new "${TWO[@]}"; FAKE_INPUT="2\n"; fake_run "$HERE/09_block_device.sh"; a=$FAKE_RC; fake_run "$HERE/10_unblock_device.sh"; b=$FAKE_RC; fake_run "$HERE/10_unblock_device.sh"
t_check "D18 block 2 → bluetoothctl block JBL · unblock (one blocked → no question) · again → nothing to do" \
    "$(r eval '[ $a = 0 ] && [ $b = 0 ] && fake_called "bluetoothctl block $JBL" && fake_called "bluetoothctl unblock $JBL" && has "no device to unblock"')"; fake_cleanup

new "${BOTH[@]}" "connected=$SONY $JBL"; fake_run "$HERE/11_show_battery.sh"
t_check "D19 battery: Sony 80 % · JBL 'not reported'" "$(r eval '[ $FAKE_RC = 0 ] && has "80 %" && has "not reported by this device"')"; fake_cleanup

new "${TWO[@]}" "paired=$SONY $JBL"; printf 'Sony | %s | audio\nJBL | %s | audio\n' "$SONY" "$JBL" > "$FAKE/devices.conf"; FAKE_ENV+=(BT_CONNECT_ALL=1); fake_run "$CONNECT"
t_check "D20 connect-all (login): both saved devices connected, nothing asked" \
    "$(r eval '[ $FAKE_RC = 0 ] && fake_called "bluetoothctl connect $SONY" && fake_called "bluetoothctl connect $JBL" && ! has "which one"')"; fake_cleanup

new "${TWO[@]}"; printf 'Sony | %s | audio\n' "$SONY" > "$FAKE/devices.conf"; fake_run "$HERE/12_auto_connect_at_login_on.sh"
af="$FAKE/.config/autostart/pc-maker-bluetooth-connect.desktop"; c="$(cat "$af" 2>&1)"; fake_run "$HERE/13_auto_connect_at_login_off.sh"; g=$([ -e "$af" ] && echo 1 || echo 0); fake_run "$HERE/13_auto_connect_at_login_off.sh"
t_check "D21 auto-connect on → autostart file (BT_CONNECT_ALL=1 · 02_connect_device.sh) · off → gone · again → nothing to do" \
    "$(r eval '[[ "$c" == *"BT_CONNECT_ALL=1"* ]] && [[ "$c" == *"02_connect_device.sh"* ]] && [ $g = 0 ] && has "nothing to do"')"; fake_cleanup

t_scripts_ok "$HERE" "D12"
t_done
