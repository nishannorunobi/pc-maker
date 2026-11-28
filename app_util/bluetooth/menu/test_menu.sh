#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# test_menu.sh — auto tests of app_util/bluetooth/menu/ (01_bluetooth_menu · 02/03 desktop launcher)
#
# Checks      M1 every numbered script of every folder listed, check/ first, with its purpose · M2 a number
#             runs that script · M3 q / end of input quits · M4 a wrong answer → ⚠, menu again ·
#             M5 launcher on → .desktop files (Terminal=true, runs the menu) · twice same · M6 off removes,
#             again → nothing to do · M7 --help · bash -n · numbered
# How         bash app_util/bluetooth/menu/test_menu.sh
# Safe        a fake PC + a temp HOME — no real .desktop file is written, no real script changes anything
# Story       PCMAKER-37 · test item PCMAKER-40
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
source "$HERE/../lib/bluetooth_common.sh"
source "$HERE/../lib/fake_pc.sh"
bt_start "$@"
MENU="$HERE/01_bluetooth_menu.sh"
has() { [[ "$FAKE_OUT" == *"$1"* ]]; }
r() { "$@"; echo $?; }
expected="$(cd "$BT_DIR" && ls -d */ | tr -d / | while read -r f; do for x in "$f"/[0-9][0-9]_*.sh; do [ -e "$x" ] && echo "$x"; done; done | grep -v '^menu/01_' | wc -l)"

t_start "test_menu — app_util/bluetooth/menu/ on a fake PC"

fake_pc_new service=enabled active=1; FAKE_INPUT="q\n"; fake_run "$MENU"
listed="$(grep -cE '^ +[0-9]+  [0-9]{2}_' <<< "$(sed 's/\x1b\[[0-9;]*m//g' <<< "$FAKE_OUT")")"
first="$(sed 's/\x1b\[[0-9;]*m//g' <<< "$FAKE_OUT" | grep -E '^ +1  ')"
t_check "M1 lists all $expected numbered scripts · check/ first · each with its purpose" \
    "$(r eval '[ "$listed" = "$expected" ] && [[ "$first" == *01_status_bluetooth*"is Bluetooth ready"* ]] && has "devices/" && [[ "$(sed "s/\x1b\[[0-9;]*m//g" <<< "$FAKE_OUT")" == *"q  quit"* ]]')"
fake_cleanup

fake_pc_new service=enabled active=1; FAKE_INPUT="1\n\nq\n"; fake_run "$MENU"
t_check "M2 typing 1 runs check/01_status_bluetooth.sh, then the menu comes back" \
    "$(r eval 'has "▶ check/01_status_bluetooth.sh" && has "✓ PASS — Bluetooth is ready" && has "press Enter for the menu" && [ "$(grep -c "Bluetooth — pc-maker" <<< "$FAKE_OUT")" = 2 ]')"
fake_cleanup

fake_pc_new; FAKE_INPUT=""; fake_run "$MENU"
t_check "M3 q or the end of the input → quits · exit 0" "$(r eval '[ $FAKE_RC = 0 ]')"
fake_cleanup

fake_pc_new; FAKE_INPUT="999\nq\n"; fake_run "$MENU"
t_check "M4 a wrong number → ⚠ + the menu again" "$(r eval 'has "is not a number from the menu" && [ "$(grep -c "Bluetooth — pc-maker" <<< "$FAKE_OUT")" = 2 ]')"
fake_cleanup

fake_pc_new; mkdir -p "$FAKE/Desktop"; fake_run "$HERE/02_desktop_launcher_on.sh"; a="$(cat "$FAKE/.local/share/applications/pc-maker-bluetooth.desktop" 2>&1)"
fake_run "$HERE/02_desktop_launcher_on.sh"; b="$(cat "$FAKE/.local/share/applications/pc-maker-bluetooth.desktop" 2>&1)"
t_check "M5 launcher on → app menu + desktop .desktop (Terminal=true, runs the menu) · twice = the same file" \
    "$(r eval '[[ "$a" == *"Terminal=true"* ]] && [[ "$a" == *"01_bluetooth_menu.sh"* ]] && [ -x "$FAKE/Desktop/pc-maker-bluetooth.desktop" ] && [ "$a" = "$b" ]')"
fake_run "$HERE/03_desktop_launcher_off.sh"; gone=$([ ! -e "$FAKE/.local/share/applications/pc-maker-bluetooth.desktop" ] && [ ! -e "$FAKE/Desktop/pc-maker-bluetooth.desktop" ] && echo 0 || echo 1)
fake_run "$HERE/03_desktop_launcher_off.sh"
t_check "M6 launcher off → both removed · again → nothing to do" "$(r eval '[ $gone = 0 ] && has "nothing to do"')"
fake_cleanup

ok=0; FAKE_OUT=""
for s in "$HERE"/*.sh; do
    bash -n "$s" || ok=1
    out="$(BT_NO_MIRROR_LOG=1 bash "$s" --help 2>&1)" && [[ "$out" == *"$(basename "$s")"* ]] || { ok=1; FAKE_OUT+="$(basename "$s"): ${out:0:150}"$'\n'; }
done
nums="$(cd "$HERE" && ls *.sh | grep -vE '^test_.*\.sh$' | grep -vE '^[0-9]{2}_')"; [ -z "$nums" ] || ok=1
t_check "M7 every script: --help · bash -n · the ones you run are numbered" $ok
t_done
