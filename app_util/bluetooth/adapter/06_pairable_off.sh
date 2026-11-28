#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 06_pairable_off.sh — pairable off
#
# What for    new devices can no longer pair with this PC (paired devices keep working)
# How         bash app_util/bluetooth/adapter/06_pairable_off.sh   (no sudo)
# Safe        twice: already off → "nothing to do"
# Test        bash app_util/bluetooth/adapter/test_adapter.sh         (fakes only)
# Story       PCMAKER-61 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
source "$(cd "$(dirname "$0")" && pwd)/../lib/bluetooth_common.sh"
source "$(cd "$(dirname "$0")" && pwd)/../lib/devices_common.sh"
bt_start "$@"
bt_environment

bt_ready_or_stop
bt_run bluetoothctl show
if [[ "$BT_OUT" == *"Pairable: no"* ]]; then bt_say ok "✓ nothing to do — pairable is already off"; exit 0; fi
bt_run_live bluetoothctl pairable off && bt_say ok "✓ pairable off"
