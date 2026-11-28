#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 02_reinstall_bluetooth.sh — reinstall the Bluetooth stack (bluez) and restart it
#
# What for    broken files, a bad update, "it worked yesterday" — your pairings and settings stay
# How         bash app_util/bluetooth/setup/02_reinstall_bluetooth.sh (asks your sudo password inside the run)
# Test        bash app_util/bluetooth/setup/test_setup.sh              (fakes only)
# Story       PCMAKER-45 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
source "$(cd "$(dirname "$0")" && pwd)/../lib/bluetooth_common.sh"
bt_start "$@"
bt_environment

bt_title "Reinstall Bluetooth — $(bt_env_line)"
rc=0
bt_do_action package.reinstall bluez || rc=1
bt_do_action service.restart bluetooth || rc=1
[ $rc = 0 ] && bt_say ok "✓ reinstalled + restarted — next: bash app_util/bluetooth/check/01_status_bluetooth.sh" \
            || bt_say fail "✗ something failed (shown above)"
exit $rc
