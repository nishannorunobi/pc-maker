#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 03_uninstall_bluetooth.sh — remove the Bluetooth packages, KEEP your pairings and settings
#
# What for    no Bluetooth wanted on this PC — 01_install_bluetooth.sh brings it back with every pairing
# Removes     blueman (window + tray icon — the desktop's Bluetooth icon goes too) · the audio module · bluez
# Keeps       /var/lib/bluetooth (pairings) · /etc/bluetooth (settings) · devices/devices.conf
# How         bash app_util/bluetooth/setup/03_uninstall_bluetooth.sh (shows the list, asks you to type yes)
# Safe        nothing installed → "nothing to do" · anything but yes → nothing changed
# Test        bash app_util/bluetooth/setup/test_setup.sh              (fakes only)
# Story       PCMAKER-45 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
PACKAGES="blueman audio bluez"

source "$(cd "$(dirname "$0")" && pwd)/../lib/bluetooth_common.sh"
source "$(cd "$(dirname "$0")" && pwd)/../lib/devices_common.sh"
bt_start "$@"
bt_environment

bt_title "Uninstall Bluetooth (pairings kept) — $(bt_env_line)"
present=()
for p in $PACKAGES; do pkg="$(bt_package "$p")"; bt_package_installed "$pkg" && { present+=("$p"); bt_say info "will remove: $pkg"; }; done
[ ${#present[@]} -gt 0 ] || { bt_say ok "✓ nothing to do — no Bluetooth package installed"; exit 0; }
bt_confirm "Bluetooth stops working on this PC; the desktop Bluetooth icon (blueman) goes too. Pairings stay."
rc=0
bt_do_action service.stop bluetooth || rc=1
for p in "${present[@]}"; do bt_do_action package.remove "$p" || rc=1; done
[ $rc = 0 ] && bt_say ok "✓ removed — pairings kept · back: bash app_util/bluetooth/setup/01_install_bluetooth.sh" \
            || bt_say fail "✗ something failed (shown above)"
exit $rc
