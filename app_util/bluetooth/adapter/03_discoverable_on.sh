#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 03_discoverable_on.sh — discoverable on
#
# What for    other devices can find this PC when they search (BlueZ turns it off again after 3 minutes)
# How         bash app_util/bluetooth/adapter/03_discoverable_on.sh   (no sudo)
# Safe        twice: already on → "nothing to do"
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
if [[ "$BT_OUT" == *"Discoverable: yes"* ]]; then bt_say ok "✓ nothing to do — discoverable is already on"; exit 0; fi
bt_run_live bluetoothctl discoverable on && bt_say ok "✓ discoverable on"
