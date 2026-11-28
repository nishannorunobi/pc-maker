#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# test_check.sh — auto tests of app_util/bluetooth/check/ (status · fix · log · version)
#
# Checks      T1–T2 status · T3–T17 fix (this PC's case first, then radio · driver · package · power ·
#             audio · no known fix · a failing fix · openrc · dnf · unknown package manager) ·
#             T25–T27 adapter Busy right after the service starts (retry) ·
#             T18 log · T19 version · T20–T22 every script: --help · bash -n · T23 known_fixes.conf line 1
# How         bash app_util/bluetooth/check/test_check.sh
# Safe        a fake PC (lib/fake_pc.sh): temp tree + fake programs, PATH = the fakes + tools/ only —
#             the real systemctl / sudo / bluetoothctl are never called, this PC is never changed
# Errors      exit 1 = a test FAILs (its output + the fake calls are shown under it)
# Story       PCMAKER-21 · test item PCMAKER-24
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
source "$HERE/../lib/bluetooth_common.sh"
source "$HERE/../lib/fake_pc.sh"
bt_start "$@"

STATUS="$HERE/01_status_bluetooth.sh"; FIX="$HERE/02_fix_bluetooth.sh"
GOOD=(service=enabled active=1)
has()    { [[ "$FAKE_OUT" == *"$1"* ]]; }
log()    { [ -f "$FAKE/FIX_LOG.md" ] && cat "$FAKE/FIX_LOG.md"; }
changed() { grep -qE '^(sudo|apt-get|dnf|modprobe|rfkill) |^systemctl enable|power on|load-module' "$FAKE/calls.log"; }
no_sudo() { ! grep -q '^sudo ' "$FAKE/calls.log"; }
r() { "$@"; echo $?; }     # → 0 / 1 for t_check

t_start "test_check — app_util/bluetooth/check/ on a fake PC"

fake_pc_new
fake_run "$STATUS"
t_check "T1 status: this PC's case (service disabled + off) → FAIL rows · exit 1 · nothing changed" \
    "$(r eval '[ $FAKE_RC = 1 ] && has "start at boot" && has "not running" && has 02_fix_bluetooth.sh && has SKIP && ! changed')"
fake_cleanup

fake_pc_new "${GOOD[@]}"; fake_run "$STATUS"
t_check "T2 status: all good → PASS · exit 0" "$(r eval '[ $FAKE_RC = 0 ] && has "✓ PASS — Bluetooth is ready" && ! has FAIL')"
fake_cleanup

fake_pc_new; fake_run "$FIX"
t_check "T3 fix: service disabled → sudo systemctl enable --now bluetooth (once) → PASS · FIX_LOG row" \
    "$(r eval '[ $FAKE_RC = 0 ] && [ "$(grep -cxF "sudo systemctl enable --now bluetooth" "$FAKE/calls.log")" = 1 ] && log | grep -q "service_disabled.*fixed.*PCMAKER-21" && has "needs your password (sudo)"')"
n="$(wc -l < "$FAKE/calls.log")"; fake_run "$FIX"
t_check "T4 fix twice: 2nd run → nothing to do, no sudo, FIX_LOG unchanged" \
    "$(r eval '[ $FAKE_RC = 0 ] && has "nothing to do" && ! tail -n +$((n + 1)) "$FAKE/calls.log" | grep -q "^sudo" && [ "$(log | grep -c service_disabled)" = 1 ]')"
fake_cleanup

fake_pc_new "${GOOD[@]}" soft=1; fake_run "$FIX"
t_check "T5 fix: radio soft-blocked → sudo rfkill unblock bluetooth → PASS" "$(r eval '[ $FAKE_RC = 0 ] && fake_called "sudo rfkill unblock bluetooth"')"
fake_cleanup

fake_pc_new "${GOOD[@]}" hard=1; fake_run "$FIX"
t_check "T6 fix: radio hard-blocked → advice (switch / Fn / BIOS) · no sudo · exit 1" \
    "$(r eval '[ $FAKE_RC = 1 ] && has "Fn key" && ! changed && log | grep -q "advice shown"')"
fake_cleanup

fake_pc_new "${GOOD[@]}" adapter=0; fake_run "$FIX"
t_check "T7 fix: no adapter → advice · exit 1" "$(r eval '[ $FAKE_RC = 1 ] && has "no Bluetooth adapter" && has "USB dongle"')"
fake_cleanup

fake_pc_new "${GOOD[@]}" drivers=bluetooth; fake_run "$FIX"
t_check "T8 fix: driver not loaded → sudo modprobe btusb" "$(r eval '[ $FAKE_RC = 0 ] && fake_called "sudo modprobe btusb"')"
fake_cleanup

fake_pc_new "${GOOD[@]}" packages=pulseaudio-module-bluetooth; fake_run "$FIX"
t_check "T9 fix: bluez missing → sudo apt-get install -y bluez" "$(r eval '[ $FAKE_RC = 0 ] && fake_called "sudo apt-get install -y bluez"')"
fake_cleanup

fake_pc_new "${GOOD[@]}" powered=0; fake_run "$FIX"
t_check "T10 fix: adapter off → bluetoothctl power on (no sudo)" "$(r eval '[ $FAKE_RC = 0 ] && fake_called "bluetoothctl power on" && no_sudo')"
fake_cleanup

fake_pc_new "${GOOD[@]}" modules=; fake_run "$FIX"
t_check "T11 fix: PulseAudio module not loaded → pactl load-module module-bluetooth-discover" \
    "$(r eval '[ $FAKE_RC = 0 ] && fake_called "pactl load-module module-bluetooth-discover"')"
fake_cleanup

fake_pc_new "${GOOD[@]}" audio=pipewire packages=bluez; fake_run "$FIX"
t_check "T12 fix: PipeWire + package missing → sudo apt-get install -y libspa-0.2-bluetooth" \
    "$(r eval '[ $FAKE_RC = 0 ] && fake_called "sudo apt-get install -y libspa-0.2-bluetooth"')"
fake_cleanup

fake_pc_new; echo "# nothing known" > "$FAKE/empty.conf"; FAKE_ENV=(BT_KNOWN_FIXES="$FAKE/empty.conf"); fake_run "$FIX"
t_check "T13 fix: no known fix → says so + 'bring … to Claude' · FIX_LOG 'open' · exit 1" \
    "$(r eval '[ $FAKE_RC = 1 ] && has "no known fix for '"'"'service_disabled'"'"'" && has Claude && log | grep -q "| open |" && ! changed')"
fake_cleanup

fake_pc_new fail=sudo; fake_run "$FIX"
t_check "T14 fix: the fix command fails → its error shown · 'failed' · exit 1" \
    "$(r eval '[ $FAKE_RC = 1 ] && has "sudo: fake failure" && log | grep -q "| failed |"')"
fake_cleanup

fake_pc_new init=openrc; fake_run "$FIX"
t_check "T15 fix: openrc → sudo rc-update add bluetooth default + rc-service bluetooth start" \
    "$(r eval '[ $FAKE_RC = 0 ] && fake_called "sudo rc-update add bluetooth default" && fake_called "sudo rc-service bluetooth start"')"
fake_cleanup

fake_pc_new "${GOOD[@]}" pkg=dnf packages=pulseaudio-module-bluetooth; fake_run "$FIX"
t_check "T16 fix: dnf PC → bluez checked with rpm, installed with sudo dnf install -y bluez" \
    "$(r eval '[ $FAKE_RC = 0 ] && fake_called "sudo dnf install -y bluez"')"
fake_cleanup

fake_pc_new "${GOOD[@]}"; rm "$FAKE/bin/apt-get"; fake_run "$STATUS"
t_check "T17 unknown package manager → ⚠ WARN + default apt, still runs" \
    "$(r eval 'has "pkg not found" && has "default: apt" && has "Bluetooth on this PC"')"
fake_cleanup

fake_pc_new "${GOOD[@]}"; fake_run "$HERE/03_show_bluetooth_log.sh"
t_check "T18 log: service + kernel Bluetooth lines shown (no sudo)" \
    "$(r eval '[ $FAKE_RC = 0 ] && has "hci0: firmware loaded" && ! sed -n "/kernel/,\$p" <<< "$FAKE_OUT" | grep -q "something else" && ! changed')"
fake_cleanup

fake_pc_new "${GOOD[@]}"; fake_run "$HERE/04_show_bluetooth_version.sh"
t_check "T19 version: bluetoothctl 5.72 · kernel · bluez 1.0-fake" "$(r eval '[ $FAKE_RC = 0 ] && has 5.72 && has 6.8.0-fake && has 1.0-fake')"
fake_cleanup

fake_pc_new "${GOOD[@]}" powered=0 busy=2; fake_run "$FIX"
t_check "T25 fix: adapter busy twice (just started) → waits + tries again → fixed on try 3 (real case 2026-11-28)" \
    "$(r eval '[ $FAKE_RC = 0 ] && [ "$(grep -c "^bluetoothctl power on" "$FAKE/calls.log")" = 3 ] && has "adapter busy" && log | grep -q "adapter_off.*| fixed |"')"
fake_cleanup

fake_pc_new "${GOOD[@]}" powered=0 busy=9; fake_run "$FIX"
t_check "T26 fix: adapter busy for good → 5 tries, then 'failed' + the Busy error shown · exit 1" \
    "$(r eval '[ $FAKE_RC = 1 ] && [ "$(grep -c "^bluetoothctl power on" "$FAKE/calls.log")" = 5 ] && has "org.bluez.Error.Busy" && log | grep -q "adapter_off.*| failed |"')"
fake_cleanup

fake_pc_new powered=0 busy=2; fake_run "$FIX"
t_check "T27 fix: this PC's real run — service off + adapter Busy after start → service fixed, power on retried → ✓ PASS" \
    "$(r eval '[ $FAKE_RC = 0 ] && fake_called "sudo systemctl enable --now bluetooth" && log | grep -q "service_disabled.*| fixed |" && log | grep -q "adapter_off.*| fixed |" && has "✓ PASS — Bluetooth is ready"')"
fake_cleanup

ok_help=0; ok_syntax=0; FAKE_OUT=""
for s in 01_status_bluetooth.sh 02_fix_bluetooth.sh 03_show_bluetooth_log.sh 04_show_bluetooth_version.sh test_check.sh checks.sh; do
    bash -n "$HERE/$s" || ok_syntax=1
    [ "$s" = checks.sh ] && continue
    out="$(BT_NO_MIRROR_LOG=1 bash "$HERE/$s" --help 2>&1)"; rc=$?
    [ $rc = 0 ] && [[ "$out" == *"$s"* ]] || { ok_help=1; FAKE_OUT+="$s rc=$rc: ${out:0:200}"$'\n'; }
done
t_check "T20 every script: --help shows its header · exit 0" $ok_help
t_check "T21 every script: bash -n OK" $ok_syntax
t_check "T22 no Python left in app_util/bluetooth/ (owner rule: pc-maker = bash)" \
    "$(r eval '[ -z "$(find "$HERE/.." -name "*.py" -o -name "__pycache__")" ]')"

first="$(grep -vE '^[[:space:]]*(#|$)' "$HERE/known_fixes.conf" | head -n 1 | tr -s ' ')"
t_check "T23 known_fixes.conf: today's fix is line 1 (service_disabled | init=systemd | service.enable bluetooth)" \
    "$(r eval '[[ "$first" == "service_disabled | init=systemd | service.enable bluetooth | PCMAKER-21" ]]')"

# every script run by hand has its number: NN_ (or NN_b_), 01 … in order, no gap; the rest = tests + sourced files
nums="$(cd "$HERE" && ls *.sh | grep -vE '^(test_.*|checks|windows)\.sh$' | grep -vE '^[0-9]{2}_' )"
seq_ok="$(cd "$HERE" && ls [0-9][0-9]_*.sh | grep -vE '^[0-9]{2}_b_' | cut -c1-2 | awk '{ if ($1 + 0 != NR) bad = 1 } END { print bad + 0 }')"
FAKE_OUT="unnumbered: $nums · order broken: $seq_ok"
t_check "T24 every script you run is numbered 01_ 02_ … in order (tests + sourced files are not)" "$(r eval '[ -z "$nums" ] && [ "$seq_ok" = 0 ]')"

t_done
