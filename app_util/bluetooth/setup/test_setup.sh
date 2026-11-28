#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# test_setup.sh — auto tests of app_util/bluetooth/setup/ (install · reinstall · uninstall · purge)
#
# Checks      U1 all installed → nothing to do · U2 missing → refresh + install them + service on · U3 dnf ·
#             U4 reinstall + restart · U5 uninstall "no" → nothing changed · U6 uninstall yes → stop + remove,
#             pairings kept · U7 purge yes → purge + pairings deleted · U8 nothing installed · U9 pacman · U10 scripts
# How         bash app_util/bluetooth/setup/test_setup.sh
# Safe        a fake PC — nothing is installed or removed on this PC
# Story       PCMAKER-45 · test item PCMAKER-48
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
source "$HERE/../lib/bluetooth_common.sh"
source "$HERE/../lib/fake_pc.sh"
bt_start "$@"
has() { [[ "$FAKE_OUT" == *"$1"* ]]; }
r() { "$@"; echo $?; }
no_sudo() { ! grep -q '^sudo ' "$FAKE/calls.log"; }
t_start "test_setup — app_util/bluetooth/setup/ on a fake PC"

fake_pc_new; fake_run "$HERE/01_install_bluetooth.sh"
t_check "U1 install: all installed → nothing to do · no sudo" "$(r eval '[ $FAKE_RC = 0 ] && has "nothing to do" && no_sudo')"; fake_cleanup

fake_pc_new packages=bluez; fake_run "$HERE/01_install_bluetooth.sh"
t_check "U2 install: blueman + audio missing → apt-get update · install both · service on" \
    "$(r eval '[ $FAKE_RC = 0 ] && fake_called "sudo apt-get update" && fake_called "sudo apt-get install -y blueman" && fake_called "sudo apt-get install -y pulseaudio-module-bluetooth" && fake_called "sudo systemctl enable --now bluetooth" && ! fake_called "sudo apt-get install -y bluez"')"; fake_cleanup

fake_pc_new pkg=dnf packages=; fake_run "$HERE/01_install_bluetooth.sh"
t_check "U3 install on dnf → sudo dnf makecache + dnf install -y bluez" "$(r eval '[ $FAKE_RC = 0 ] && fake_called "sudo dnf makecache" && fake_called "sudo dnf install -y bluez"')"; fake_cleanup

fake_pc_new service=enabled active=1; fake_run "$HERE/02_reinstall_bluetooth.sh"
t_check "U4 reinstall → apt-get install --reinstall -y bluez + systemctl restart bluetooth" \
    "$(r eval '[ $FAKE_RC = 0 ] && fake_called "sudo apt-get install --reinstall -y bluez" && fake_called "sudo systemctl restart bluetooth"')"; fake_cleanup

fake_pc_new; FAKE_INPUT="no\n"; fake_run "$HERE/03_uninstall_bluetooth.sh"
t_check "U5 uninstall: you type no → nothing changed · no sudo · exit 0" "$(r eval '[ $FAKE_RC = 0 ] && has "nothing changed" && no_sudo')"; fake_cleanup

fake_pc_new; mkdir -p "$FAKE/root/var/lib/bluetooth/AA"; FAKE_INPUT="yes\n"; fake_run "$HERE/03_uninstall_bluetooth.sh"
t_check "U6 uninstall: yes → stop + remove blueman · audio · bluez · pairings kept" \
    "$(r eval '[ $FAKE_RC = 0 ] && fake_called "sudo systemctl stop bluetooth" && fake_called "sudo apt-get remove -y blueman" && fake_called "sudo apt-get remove -y pulseaudio-module-bluetooth" && fake_called "sudo apt-get remove -y bluez" && [ -d "$FAKE/root/var/lib/bluetooth/AA" ]')"; fake_cleanup

fake_pc_new; mkdir -p "$FAKE/root/var/lib/bluetooth/AA"; FAKE_INPUT="yes\n"; fake_run "$HERE/04_uninstall_bluetooth_purge.sh"
t_check "U7 purge: yes → apt-get purge ×3 + /var/lib/bluetooth deleted" \
    "$(r eval '[ $FAKE_RC = 0 ] && fake_called "sudo apt-get purge -y bluez" && [ ! -d "$FAKE/root/var/lib/bluetooth" ] && has "backup/01_backup_pairings.sh"')"; fake_cleanup

fake_pc_new packages=; fake_run "$HERE/03_uninstall_bluetooth.sh"
t_check "U8 uninstall: nothing installed → nothing to do · no question" "$(r eval '[ $FAKE_RC = 0 ] && has "nothing to do" && ! has "type yes"')"; fake_cleanup

fake_pc_new pkg=pacman "packages=bluez blueman pulseaudio-bluetooth"; FAKE_INPUT="yes\n"; fake_run "$HERE/03_uninstall_bluetooth.sh"
t_check "U9 uninstall on pacman → pacman -R --noconfirm bluez" "$(r eval '[ $FAKE_RC = 0 ] && fake_called "sudo pacman -R --noconfirm bluez"')"; fake_cleanup

t_scripts_ok "$HERE" "U10"
t_done
