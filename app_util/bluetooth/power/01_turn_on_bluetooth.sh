#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 01_turn_on_bluetooth.sh — switch Bluetooth on: radio · service · adapter
#
# What for    everything needed for Bluetooth to work, in order: unblock the radio → start the service → power the adapter on
# How         bash app_util/bluetooth/power/01_turn_on_bluetooth.sh   (asks your sudo password inside the run)
# Safe        twice: all on → "nothing to do"
# Test        bash app_util/bluetooth/power/test_power.sh             (fakes only)
# Story       PCMAKER-53 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
source "$(cd "$(dirname "$0")" && pwd)/../lib/bluetooth_common.sh"
source "$(cd "$(dirname "$0")" && pwd)/power.sh"
bt_start "$@"
bt_environment

done_any=0; rc=0
if bt_radio_blocked; then bt_do_action rfkill.unblock bluetooth || rc=1; done_any=1; fi
if ! bt_service_active; then bt_do_action service.start bluetooth || rc=1; done_any=1; fi
if ! bt_adapter_powered; then bt_do_action adapter.power_on "" || rc=1; done_any=1; fi
if [ $done_any = 0 ]; then bt_say ok "✓ nothing to do — Bluetooth is already on"; exit 0; fi
if bt_adapter_powered; then bt_say ok "✓ Bluetooth on"; exit 0; fi
bt_say fail "✗ still off (shown above) — run: bash app_util/bluetooth/check/02_fix_bluetooth.sh"; exit 1
