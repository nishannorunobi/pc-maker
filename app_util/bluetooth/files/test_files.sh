#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# test_files.sh — auto tests of app_util/bluetooth/files/ (send · receive on/off · received folder)
#
# Checks      F1 send: the file you give (quotes / file:// stripped) → blueman-sendto -d phone · F2 no such file ·
#             F3 bluetooth-sendto when no blueman · F4 no send tool · F5 receive on → obexd --root --auto-accept,
#             twice → nothing · off → stopped · off again → nothing · F6 open folder · F7 scripts
# How         bash app_util/bluetooth/files/test_files.sh
# Safe        a fake PC + temp HOME — nothing is sent, no real obexd is started
# Story       PCMAKER-93 · test item PCMAKER-96
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
source "$HERE/../lib/bluetooth_common.sh"
source "$HERE/../lib/fake_pc.sh"
bt_start "$@"
has() { [[ "$FAKE_OUT" == *"$1"* ]]; }
r() { "$@"; echo $?; }
PHONE="CC:DD:EE:00:11:22"; SONY="AA:BB:CC:11:22:33"
ON=(service=enabled active=1 "nearby=$SONY|Sony WH-1000XM4|audio-headset;$PHONE|Pixel 8|phone" "paired=$SONY $PHONE")
t_start "test_files — app_util/bluetooth/files/ on a fake PC"

fake_pc_new "${ON[@]}"; echo hi > "$FAKE/photo 1.jpg"; FAKE_INPUT="'$FAKE/photo 1.jpg'\n"; fake_run "$HERE/01_send_file_to_phone.sh"
t_check "F1 send: dragged path ('…' stripped) → the phone (only one) → blueman-sendto -d phone file" \
    "$(r eval '[ $FAKE_RC = 0 ] && grep -qF "blueman-sendto -d $PHONE $FAKE/photo 1.jpg" "$FAKE/calls.log" && has "sent photo 1.jpg → Pixel 8"')"; fake_cleanup

fake_pc_new "${ON[@]}"; FAKE_INPUT="/no/such/file\n"; fake_run "$HERE/01_send_file_to_phone.sh"
t_check "F2 send: no such file → says so · exit 1 · nothing sent" "$(r eval '[ $FAKE_RC = 1 ] && has "no such file" && ! grep -q sendto "$FAKE/calls.log"')"; fake_cleanup

fake_pc_new "${ON[@]}" sendto=bluetooth-sendto; echo hi > "$FAKE/a.txt"; FAKE_INPUT="file://$FAKE/a.txt\n"; fake_run "$HERE/01_send_file_to_phone.sh"
t_check "F3 send: no blueman → bluetooth-sendto --device=phone (file:// stripped)" "$(r eval '[ $FAKE_RC = 0 ] && fake_called "bluetooth-sendto --device=$PHONE $FAKE/a.txt"')"; fake_cleanup

fake_pc_new "${ON[@]}" sendto=; echo hi > "$FAKE/a.txt"; FAKE_INPUT="$FAKE/a.txt\n"; fake_run "$HERE/01_send_file_to_phone.sh"
t_check "F4 send: no send tool → how to install · exit 1" "$(r eval '[ $FAKE_RC = 1 ] && has "no send tool"')"; fake_cleanup

fake_pc_new "${ON[@]}"; fake_run "$HERE/02_receive_files_on.sh"; a=$FAKE_RC; pid="$(cat "$FAKE/.cache/pc-maker/bluetooth_obexd.pid" 2>&1)"
fake_run "$HERE/02_receive_files_on.sh"; b="$FAKE_OUT"; fake_run "$HERE/03_receive_files_off.sh"; c=$FAKE_RC; alive=$([ -d "/proc/$pid" ] && echo yes || echo no); fake_run "$HERE/03_receive_files_off.sh"
t_check "F5 receive on → obexd --root=~/Downloads/Bluetooth --auto-accept · twice → nothing · off → stopped · again → nothing" \
    "$(r eval '[ $a = 0 ] && grep -q "^obexd --root=$FAKE/Downloads/Bluetooth --auto-accept --nodetach" "$FAKE/calls.log" && [[ "$b" == *"nothing to do"* ]] && [ $c = 0 ] && [ $alive = no ] && has "nothing to do"')"; fake_cleanup

fake_pc_new "${ON[@]}"; fake_run "$HERE/04_open_received_folder.sh"; sleep 0.3
t_check "F6 open folder → made · xdg-open ~/Downloads/Bluetooth" "$(r eval '[ $FAKE_RC = 0 ] && [ -d "$FAKE/Downloads/Bluetooth" ] && grep -q "^xdg-open $FAKE/Downloads/Bluetooth" "$FAKE/calls.log"')"; fake_cleanup

t_scripts_ok "$HERE" "F7"
t_done
