#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# test_open.sh — auto tests of app_util/bluetooth/open/ (open_bluetooth · open_sound_settings)
#
# Checks      O1 Blueman · O2 GNOME fallback · O3 none → install hint · O4 service off → ⚠ ·
#             O5 sound → pavucontrol · O6 nothing that changes the PC · O7 --help + bash -n
# How         bash app_util/bluetooth/open/test_open.sh
# Safe        a fake PC (lib/fake_pc.sh): the windows are fakes that end at once, their messages go to a
#             temp logs/ — nothing opens on this PC, nothing is written into pc-maker/logs/
# Errors      exit 1 = a test FAILs
# Story       PCMAKER-21 · test item PCMAKER-24
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
source "$HERE/../lib/bluetooth_common.sh"
source "$HERE/../lib/fake_pc.sh"
bt_start "$@"

BT="$HERE/open_bluetooth.sh"; SOUND="$HERE/open_sound_settings.sh"
GOOD=(service=enabled active=1)
has() { [[ "$FAKE_OUT" == *"$1"* ]]; }
r() { "$@"; echo $?; }
started() {        # the window starts detached: wait (≤ 3 s) for its fake to write its call
    local i
    for i in $(seq 1 60); do grep -q "^$1" "$FAKE/calls.log" && return 0; sleep 0.05; done
    return 1
}
FAKE_TOOLS+=" seq"

t_start "test_open — app_util/bluetooth/open/ on a fake PC"

fake_pc_new "${GOOD[@]}"; fake_run "$BT"
t_check "O1 bluetooth: Blueman found → blueman-manager started · pairing steps shown · exit 0" \
    "$(r eval '[ $FAKE_RC = 0 ] && started blueman-manager && has "Pair → Trust → Connect" && [ -f "$FAKE/logs/app_util/bluetooth/open/blueman-manager_window.log" ]')"
fake_cleanup

fake_pc_new "${GOOD[@]}" windows=gnome-control-center; fake_run "$BT"
t_check "O2 bluetooth: no Blueman → gnome-control-center bluetooth" "$(r eval '[ $FAKE_RC = 0 ] && started "gnome-control-center bluetooth"')"
fake_cleanup

fake_pc_new "${GOOD[@]}" windows=; fake_run "$BT"
t_check "O3 bluetooth: no window program → ✗ + which script installs one · exit 1" "$(r eval '[ $FAKE_RC = 1 ] && has install_bluetooth.sh')"
fake_cleanup

fake_pc_new; fake_run "$BT"
t_check "O4 bluetooth: service not running → ⚠ run fix_bluetooth.sh first (still opens)" \
    "$(r eval '[ $FAKE_RC = 0 ] && has fix_bluetooth.sh && started blueman-manager')"
fake_cleanup

fake_pc_new "${GOOD[@]}"; fake_run "$SOUND"
t_check "O5 sound: pavucontrol started · A2DP hint" "$(r eval '[ $FAKE_RC = 0 ] && started pavucontrol && has A2DP')"
fake_cleanup

fake_pc_new "${GOOD[@]}"; fake_run "$BT"; started blueman-manager
t_check "O6 nothing that changes the PC is called (no sudo / systemctl enable)" "$(r eval '! grep -qE "^sudo|enable" "$FAKE/calls.log"')"
fake_cleanup

ok=0; FAKE_OUT=""
for s in open_bluetooth.sh open_sound_settings.sh test_open.sh windows.sh; do
    bash -n "$HERE/$s" || ok=1
    [ "$s" = windows.sh ] && continue
    out="$(BT_NO_MIRROR_LOG=1 bash "$HERE/$s" --help 2>&1)" && [[ "$out" == *"$s"* ]] || { ok=1; FAKE_OUT+="$s: ${out:0:200}"$'\n'; }
done
t_check "O7 every script: --help shows its header · bash -n OK" $ok

t_done
