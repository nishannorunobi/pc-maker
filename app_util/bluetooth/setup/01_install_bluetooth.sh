#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 01_install_bluetooth.sh — install everything Bluetooth needs on this PC (safe to repeat)
#
# What for    a fresh PC: bluez (the Bluetooth stack) · blueman (window + tray icon) · the audio module
#             (PulseAudio or PipeWire, found by itself) — then the service on, now and at every boot
# How         bash app_util/bluetooth/setup/01_install_bluetooth.sh   (asks your sudo password inside the run)
# Safe        twice: all installed → "nothing to do" · only the missing ones are installed
# Then        bash app_util/bluetooth/check/01_status_bluetooth.sh
# Test        bash app_util/bluetooth/setup/test_setup.sh              (fakes only)
# Story       PCMAKER-45 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
PACKAGES="bluez blueman audio"

source "$(cd "$(dirname "$0")" && pwd)/../lib/bluetooth_common.sh"
bt_start "$@"
bt_environment

bt_title "Install Bluetooth — $(bt_env_line)"
missing=()
for p in $PACKAGES; do
    pkg="$(bt_package "$p")"
    if bt_package_installed "$pkg"; then bt_row "$pkg" pass "installed"; else bt_row "$pkg" fail "missing"; missing+=("$p"); fi
done
if [ ${#missing[@]} = 0 ]; then
    bt_say ok "✓ nothing to do — everything is installed"
    bt_say info "next: bash app_util/bluetooth/check/02_fix_bluetooth.sh (turns the service on if needed)"
    exit 0
fi
rc=0
bt_do_action package.refresh "" || rc=1
for p in "${missing[@]}"; do bt_do_action package.install "$p" || rc=1; done
bt_do_action service.enable bluetooth || rc=1
if [ $rc = 0 ]; then bt_say ok "✓ installed + service on — next: bash app_util/bluetooth/check/01_status_bluetooth.sh"
else bt_say fail "✗ something failed (shown above) — run this script again, or bring the screen to Claude"; fi
exit $rc
