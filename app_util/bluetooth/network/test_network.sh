#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# test_network.sh — auto tests of app_util/bluetooth/network/ (phone internet on / off)
#
# Checks      N1 on: connection made once (bt-type panu, the phone's address) + up · N2 on twice → nothing ·
#             N3 off → down · off again → nothing · N4 the phone refuses → hint · exit 1 · N5 no nmcli · N6 scripts
# How         bash app_util/bluetooth/network/test_network.sh
# Safe        a fake PC with a fake nmcli — no real network connection is made
# Story       PCMAKER-101 · test item PCMAKER-104
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
source "$HERE/../lib/bluetooth_common.sh"
source "$HERE/../lib/fake_pc.sh"
bt_start "$@"
has() { [[ "$FAKE_OUT" == *"$1"* ]]; }
r() { "$@"; echo $?; }
PHONE="CC:DD:EE:00:11:22"; CON="pc-maker-bt-CCDDEE001122"
ON=(service=enabled active=1 "nearby=$PHONE|Pixel 8|phone" "paired=$PHONE")
t_start "test_network — app_util/bluetooth/network/ on a fake PC"

fake_pc_new "${ON[@]}"; fake_run "$HERE/01_phone_internet_on.sh"; a=$FAKE_RC
t_check "N1 on → nmcli connection add type bluetooth con-name $CON bt-type panu bluetooth.bdaddr phone · up" \
    "$(r eval '[ $a = 0 ] && fake_called "nmcli connection add type bluetooth con-name $CON bt-type panu bluetooth.bdaddr $PHONE" && fake_called "nmcli connection up $CON"')"
fake_run "$HERE/01_phone_internet_on.sh"
t_check "N2 on twice → nothing to do · the connection made only once" "$(r eval 'has "nothing to do" && [ "$(grep -c "connection add" "$FAKE/calls.log")" = 1 ]')"
fake_run "$HERE/02_phone_internet_off.sh"; a=$FAKE_RC; fake_run "$HERE/02_phone_internet_off.sh"
t_check "N3 off → nmcli connection down · again → nothing to do" "$(r eval '[ $a = 0 ] && fake_called "nmcli connection down $CON" && has "nothing to do"')"; fake_cleanup

fake_pc_new "${ON[@]}"; echo 1 > "$FAKE/state/nm_fail"; fake_run "$HERE/01_phone_internet_on.sh"
t_check "N4 the phone refuses (tethering off) → its error + 'Bluetooth tethering on?' · exit 1" "$(r eval '[ $FAKE_RC = 1 ] && has "activation failed" && has "tethering on"')"; fake_cleanup

fake_pc_new "${ON[@]}"; rm "$FAKE/bin/nmcli"; fake_run "$HERE/01_phone_internet_on.sh"
t_check "N5 no nmcli → 'needs NetworkManager' · exit 1" "$(r eval '[ $FAKE_RC = 1 ] && has NetworkManager')"; fake_cleanup

t_scripts_ok "$HERE" "N6"
t_done
