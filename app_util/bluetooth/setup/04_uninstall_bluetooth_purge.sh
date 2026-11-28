#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 04_uninstall_bluetooth_purge.sh — remove Bluetooth COMPLETELY: packages, settings AND every pairing
#
# What for    a clean start — every paired device must be paired again afterwards
# Removes     blueman · the audio module · bluez (with their settings) · /var/lib/bluetooth (pairings)
# Before      bash app_util/bluetooth/backup/01_backup_pairings.sh   (keeps a copy of the pairings)
# How         bash app_util/bluetooth/setup/04_uninstall_bluetooth_purge.sh (asks you to type yes)
# Safe        anything but yes → nothing changed · devices/devices.conf stays (your list of devices)
# Test        bash app_util/bluetooth/setup/test_setup.sh              (fakes only)
# Story       PCMAKER-45 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
PACKAGES="blueman audio bluez"
PAIRINGS_DIR="/var/lib/bluetooth"

source "$(cd "$(dirname "$0")" && pwd)/../lib/bluetooth_common.sh"
source "$(cd "$(dirname "$0")" && pwd)/../lib/devices_common.sh"
bt_start "$@"
bt_environment
pairings="$BT_ROOT$PAIRINGS_DIR"

bt_title "Uninstall Bluetooth COMPLETELY (pairings too) — $(bt_env_line)"
present=()
for p in $PACKAGES; do pkg="$(bt_package "$p")"; bt_package_installed "$pkg" && { present+=("$p"); bt_say info "will purge: $pkg"; }; done
[ -d "$pairings" ] && bt_say info "will delete: $PAIRINGS_DIR (every pairing)"
[ ${#present[@]} -gt 0 ] || [ -d "$pairings" ] || { bt_say ok "✓ nothing to do — nothing left to remove"; exit 0; }
bt_confirm "EVERY pairing is deleted — each device must be paired again. A copy first? bash app_util/bluetooth/backup/01_backup_pairings.sh"
rc=0
bt_do_action service.stop bluetooth || rc=1
for p in "${present[@]}"; do bt_do_action package.purge "$p" || rc=1; done
if [ -d "$pairings" ]; then bt_run_live --sudo rm -rf "$pairings" || rc=1; fi
[ $rc = 0 ] && bt_say ok "✓ removed completely · back: bash app_util/bluetooth/setup/01_install_bluetooth.sh" \
            || bt_say fail "✗ something failed (shown above)"
exit $rc
