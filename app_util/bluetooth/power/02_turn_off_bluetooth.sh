#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 02_turn_off_bluetooth.sh — switch the Bluetooth adapter off (saves battery)
#
# What for    adapter off — devices disconnect; the service keeps running, so 01_turn_on_bluetooth.sh is quick
# How         bash app_util/bluetooth/power/02_turn_off_bluetooth.sh   (no sudo)
# Safe        twice: already off → "nothing to do"
# Test        bash app_util/bluetooth/power/test_power.sh             (fakes only)
# Story       PCMAKER-53 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
source "$(cd "$(dirname "$0")" && pwd)/../lib/bluetooth_common.sh"
source "$(cd "$(dirname "$0")" && pwd)/power.sh"
bt_start "$@"
bt_environment

if ! bt_adapter_powered; then bt_say ok "✓ nothing to do — the adapter is already off"; exit 0; fi
bt_do_action adapter.power_off "" && bt_say ok "✓ Bluetooth adapter off · on again: bash app_util/bluetooth/power/01_turn_on_bluetooth.sh"
