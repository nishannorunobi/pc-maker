#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 07_reload_driver.sh — unload + load the Bluetooth driver (btusb) — for a stuck adapter
#
# What for    no adapter seen, adapter does not answer, after sleep/resume — the driver starts fresh, then the adapter is powered on
# How         bash app_util/bluetooth/adapter/07_reload_driver.sh   (asks your sudo password inside the run)
# Safe        pairings and settings stay; devices reconnect afterwards
# Test        bash app_util/bluetooth/adapter/test_adapter.sh         (fakes only)
# Story       PCMAKER-61 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
source "$(cd "$(dirname "$0")" && pwd)/../lib/bluetooth_common.sh"
source "$(cd "$(dirname "$0")" && pwd)/../lib/devices_common.sh"
bt_start "$@"
bt_environment

rc=0
bt_do_action module.unload btusb || rc=1
bt_do_action module.load btusb || rc=1
bt_wait_adapter || bt_do_action adapter.power_on "" || rc=1
[ $rc = 0 ] && bt_say ok "✓ driver reloaded · adapter on" || bt_say fail "✗ something failed (shown above) — next: bash app_util/bluetooth/check/03_show_bluetooth_log.sh"
exit $rc
