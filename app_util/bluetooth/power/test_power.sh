#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# test_power.sh — auto tests of app_util/bluetooth/power/ (on · off · restart · at boot · radio · auto power on)
#
# Checks      P1 on: all off → unblock · start · power on · P2 on: all on → nothing · P3 off + twice ·
#             P4 restart · P5 at boot on + twice · P6 at boot off · P7 openrc at boot · P8 block / unblock ·
#             P9 AutoEnable: #line → set + backup kept, twice → nothing · P10 no main.conf → made · P11 scripts
# How         bash app_util/bluetooth/power/test_power.sh
# Safe        a fake PC — the real service, radio and /etc/bluetooth are never touched
# Story       PCMAKER-53 · test item PCMAKER-56
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
source "$HERE/../lib/bluetooth_common.sh"
source "$HERE/../lib/fake_pc.sh"
bt_start "$@"
has() { [[ "$FAKE_OUT" == *"$1"* ]]; }
r() { "$@"; echo $?; }
no_sudo() { ! grep -q '^sudo ' "$FAKE/calls.log"; }
ON=(service=enabled active=1)
t_start "test_power — app_util/bluetooth/power/ on a fake PC"

fake_pc_new soft=1 active=0 powered=0; fake_run "$HERE/01_turn_on_bluetooth.sh"
t_check "P1 on: radio blocked · service off · adapter off → unblock · start · power on → ✓ on" \
    "$(r eval '[ $FAKE_RC = 0 ] && fake_called "sudo rfkill unblock bluetooth" && fake_called "sudo systemctl start bluetooth" && fake_called "bluetoothctl power on" && has "✓ Bluetooth on"')"; fake_cleanup

fake_pc_new "${ON[@]}"; fake_run "$HERE/01_turn_on_bluetooth.sh"
t_check "P2 on: all on → nothing to do · no sudo" "$(r eval '[ $FAKE_RC = 0 ] && has "nothing to do" && no_sudo')"; fake_cleanup

fake_pc_new "${ON[@]}"; fake_run "$HERE/02_turn_off_bluetooth.sh"; a=$FAKE_RC; fake_run "$HERE/02_turn_off_bluetooth.sh"
t_check "P3 off → bluetoothctl power off · twice → nothing to do" "$(r eval '[ $a = 0 ] && fake_called "bluetoothctl power off" && has "nothing to do"')"; fake_cleanup

fake_pc_new "${ON[@]}"; fake_run "$HERE/03_restart_bluetooth.sh"
t_check "P4 restart → sudo systemctl restart bluetooth · adapter on" "$(r eval '[ $FAKE_RC = 0 ] && fake_called "sudo systemctl restart bluetooth" && has "restarted"')"; fake_cleanup

fake_pc_new active=1; fake_run "$HERE/04_start_at_boot_on.sh"; a=$FAKE_RC; fake_run "$HERE/04_start_at_boot_on.sh"
t_check "P5 at boot on → sudo systemctl enable bluetooth · twice → nothing to do" "$(r eval '[ $a = 0 ] && fake_called "sudo systemctl enable bluetooth" && has "nothing to do"')"; fake_cleanup

fake_pc_new "${ON[@]}"; fake_run "$HERE/05_start_at_boot_off.sh"
t_check "P6 at boot off → sudo systemctl disable bluetooth" "$(r eval '[ $FAKE_RC = 0 ] && fake_called "sudo systemctl disable bluetooth"')"; fake_cleanup

fake_pc_new init=openrc active=1; fake_run "$HERE/04_start_at_boot_on.sh"
t_check "P7 openrc: at boot on → sudo rc-update add bluetooth default" "$(r eval '[ $FAKE_RC = 0 ] && fake_called "sudo rc-update add bluetooth default"')"; fake_cleanup

fake_pc_new "${ON[@]}"; fake_run "$HERE/06_block_radio.sh"; a=$FAKE_RC; fake_run "$HERE/07_unblock_radio.sh"; b=$FAKE_RC; fake_run "$HERE/07_unblock_radio.sh"
t_check "P8 block → rfkill block · unblock → rfkill unblock · unblock again → nothing to do" \
    "$(r eval '[ $a = 0 ] && [ $b = 0 ] && fake_called "sudo rfkill block bluetooth" && fake_called "sudo rfkill unblock bluetooth" && has "nothing to do"')"; fake_cleanup

fake_pc_new "${ON[@]}"; mkdir -p "$FAKE/root/etc/bluetooth"; printf '[General]\nName=x\n\n[Policy]\n#AutoEnable=true\nReconnectAttempts=7\n' > "$FAKE/root/etc/bluetooth/main.conf"
fake_run "$HERE/08_auto_power_on_at_start.sh"; a=$FAKE_RC; c="$(cat "$FAKE/root/etc/bluetooth/main.conf")"; fake_run "$HERE/08_auto_power_on_at_start.sh"
t_check "P9 auto power on: #AutoEnable → AutoEnable=true under [Policy] · rest kept · backup kept · twice → nothing to do" \
    "$(r eval '[ $a = 0 ] && grep -qx "AutoEnable=true" <<< "$c" && grep -q "ReconnectAttempts=7" <<< "$c" && grep -q "Name=x" <<< "$c" && ls "$FAKE/root/etc/bluetooth/" | grep -q "main.conf.bak_" && has "nothing to do"')"; fake_cleanup

fake_pc_new "${ON[@]}"; fake_run "$HERE/08_auto_power_on_at_start.sh"
t_check "P10 no main.conf → made with [Policy] AutoEnable=true" "$(r eval '[ $FAKE_RC = 0 ] && grep -qx "AutoEnable=true" "$FAKE/root/etc/bluetooth/main.conf" && grep -qx "\[Policy\]" "$FAKE/root/etc/bluetooth/main.conf"')"; fake_cleanup

t_scripts_ok "$HERE" "P11"
t_done
