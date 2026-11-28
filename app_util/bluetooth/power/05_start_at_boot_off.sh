#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 05_start_at_boot_off.sh — Bluetooth does NOT start at boot
#
# What for    the service is disabled — start it by hand when needed: power/01_turn_on_bluetooth.sh
# How         bash app_util/bluetooth/power/05_start_at_boot_off.sh   (asks your sudo password inside the run)
# Safe        twice: already off → "nothing to do"
# Test        bash app_util/bluetooth/power/test_power.sh             (fakes only)
# Story       PCMAKER-53 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
source "$(cd "$(dirname "$0")" && pwd)/../lib/bluetooth_common.sh"
source "$(cd "$(dirname "$0")" && pwd)/power.sh"
bt_start "$@"
bt_environment

if ! bt_service_enabled; then bt_say ok "✓ nothing to do — Bluetooth already does not start at boot"; exit 0; fi
bt_do_action service.boot_off bluetooth && bt_say ok "✓ Bluetooth no longer starts at boot"
