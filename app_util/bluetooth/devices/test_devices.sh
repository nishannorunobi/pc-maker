#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# test_devices.sh — auto tests of app_util/bluetooth/devices/ (01_pair_device · 02_connect_device)
#
# Checks      D1 not ready → stop · D2 pick 2 → pair · trust · connect · saved · D3 nothing found ·
#             D4 3 wrong answers · D5 already paired → skipped, run twice → one line · D6 connect Busy →
#             retried · D7 connect fails → hints · D8 no saved device · D9 one saved → no question ·
#             D10 two saved → pick · D11 already connected · D12 --help · bash -n · numbered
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
conf() { cat "$FAKE/devices.conf" 2>/dev/null; }
pairs() { grep -c " pair " "$FAKE/calls.log"; }

t_start "test_devices — app_util/bluetooth/devices/ on a fake PC"

new "${TWO[@]/active=1/active=0}"; FAKE_INPUT="\n1\n"; fake_run "$PAIR"
t_check "D1 pair: Bluetooth not ready → '02_fix_bluetooth.sh first' · exit 1 · nothing scanned" \
    "$(r eval '[ $FAKE_RC = 1 ] && has 02_fix_bluetooth.sh && ! grep -q "scan\|pair" "$FAKE/calls.log"')"
fake_cleanup

new "${TWO[@]}"; FAKE_INPUT="\n2\n"; fake_run "$PAIR"
t_check "D2 pair: 2 found, you type 2 → JBL paired · trusted · connected · saved in devices.conf · exit 0" \
    "$(r eval '[ $FAKE_RC = 0 ] && fake_called "bluetoothctl --agent NoInputNoOutput pair $JBL" && fake_called "bluetoothctl trust $JBL" && fake_called "bluetoothctl connect $JBL" && conf | grep -qF "JBL Flip 5 | $JBL | audio-card" && has "play some sound" && ! grep -qE " (pair|connect) $SONY" "$FAKE/calls.log"')"
fake_cleanup

new service=enabled active=1; FAKE_INPUT="\n1\n"; fake_run "$PAIR"
t_check "D3 pair: nothing found → 'pairing mode … close by?' · exit 1" "$(r eval '[ $FAKE_RC = 1 ] && has "no device found"')"
fake_cleanup

new "${TWO[@]}"; FAKE_INPUT="\n9\nx\n0\n"; fake_run "$PAIR"
t_check "D4 pair: 3 wrong answers (9 · x · 0) → 'no device chosen' · exit 1 · nothing paired" \
    "$(r eval '[ $FAKE_RC = 1 ] && has "no device chosen" && [ "$(pairs)" = 0 ]')"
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

ok=0; FAKE_OUT=""
for s in 01_pair_device.sh 02_connect_device.sh devices.sh test_devices.sh; do
    bash -n "$HERE/$s" || ok=1
    [ "$s" = devices.sh ] && continue
    out="$(BT_NO_MIRROR_LOG=1 bash "$HERE/$s" --help 2>&1)" && [[ "$out" == *"$s"* ]] || { ok=1; FAKE_OUT+="$s: ${out:0:200}"$'\n'; }
done
nums="$(cd "$HERE" && ls *.sh | grep -vE '^(test_.*|devices)\.sh$' | grep -vE '^[0-9]{2}_')"
[ -z "$nums" ] || { ok=1; FAKE_OUT+="unnumbered: $nums"; }
t_check "D12 every script: --help · bash -n · the ones you run are numbered" $ok

t_done
