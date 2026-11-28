#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 08_reset_adapter.sh — reset the adapter (hardware reset of hci0)
#
# What for    the adapter is there but nothing works — a reset is lighter than reloading the driver
# How         bash app_util/bluetooth/adapter/08_reset_adapter.sh   (asks your sudo password inside the run)
# Safe        pairings and settings stay
# Test        bash app_util/bluetooth/adapter/test_adapter.sh         (fakes only)
# Story       PCMAKER-61 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
source "$(cd "$(dirname "$0")" && pwd)/../lib/bluetooth_common.sh"
source "$(cd "$(dirname "$0")" && pwd)/../lib/devices_common.sh"
bt_start "$@"
bt_environment

rc=0
if bt_have hciconfig; then bt_run_live --sudo hciconfig hci0 reset || rc=1
else bt_run_live --sudo btmgmt --index 0 power off || rc=1; bt_run_live --sudo btmgmt --index 0 power on || rc=1; fi
bt_wait_adapter || bt_do_action adapter.power_on "" || rc=1
[ $rc = 0 ] && bt_say ok "✓ adapter reset · on" || bt_say fail "✗ still not working — next: bash app_util/bluetooth/adapter/07_reload_driver.sh"
exit $rc
