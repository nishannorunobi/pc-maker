#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# test_environments.sh — the fix works on every kind of Linux: 3 package managers × 2 inits × 2 audio stacks
#
# Checks      E1–E12 a fake PC of each environment (apt · dnf · pacman × systemd · openrc × PulseAudio · PipeWire)
#             with Bluetooth broken the same way (bluez + the audio package missing, service off) →
#             check/02_fix_bluetooth.sh installs with THAT package manager + package names, starts the service
#             with THAT init → ✓ PASS
# How         bash app_util/bluetooth/test_environments.sh
# Safe        fake PCs only — nothing is installed or started on this PC
# Story       PCMAKER-117 · test item PCMAKER-120
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
source "$HERE/lib/bluetooth_common.sh"
source "$HERE/lib/fake_pc.sh"
bt_start "$@"
r() { "$@"; echo $?; }
t_start "test_environments — check/02_fix_bluetooth.sh on 12 kinds of Linux (fakes)"
n=0
for pkg in apt dnf pacman; do for init in systemd openrc; do for audio in pulseaudio pipewire; do
    n=$((n + 1))
    BT_PKG=$pkg BT_AUDIO=$audio; apkg="$(bt_package audio)"
    case $pkg in apt) inst="apt-get install -y" ;; dnf) inst="dnf install -y" ;; pacman) inst="pacman -S --noconfirm --needed" ;; esac
    case $init in systemd) svc="sudo systemctl enable --now bluetooth" ;; openrc) svc="sudo rc-service bluetooth start" ;; esac
    fake_pc_new pkg=$pkg init=$init audio=$audio packages=blueman; fake_run "$HERE/check/02_fix_bluetooth.sh"
    t_check "E$n $pkg · $init · $audio → sudo $inst bluez + $apkg · $svc → ✓ PASS" \
        "$(r eval '[ $FAKE_RC = 0 ] && fake_called "sudo $inst bluez" && fake_called "sudo $inst $apkg" && fake_called "$svc" && [[ "$FAKE_OUT" == *"✓ PASS — Bluetooth is ready"* ]]')"
    fake_cleanup
done; done; done
t_done
