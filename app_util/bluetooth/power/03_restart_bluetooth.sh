#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 03_restart_bluetooth.sh — restart the Bluetooth service (the first thing to try)
#
# What for    devices act strange, sound cuts, "it worked yesterday" — restart the service, wait for the adapter, power it on
# How         bash app_util/bluetooth/power/03_restart_bluetooth.sh   (asks your sudo password inside the run)
# Safe        any time: pairings and settings stay
# Test        bash app_util/bluetooth/power/test_power.sh             (fakes only)
# Story       PCMAKER-53 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
source "$(cd "$(dirname "$0")" && pwd)/../lib/bluetooth_common.sh"
source "$(cd "$(dirname "$0")" && pwd)/power.sh"
bt_start "$@"
bt_environment

bt_do_action service.restart bluetooth || { bt_say fail "✗ restart failed (shown above)"; exit 1; }
bt_adapter_powered || bt_do_action adapter.power_on "" || true
if bt_adapter_powered; then bt_say ok "✓ restarted · adapter on"; else bt_say fail "✗ adapter still off — run: bash app_util/bluetooth/check/02_fix_bluetooth.sh"; exit 1; fi
