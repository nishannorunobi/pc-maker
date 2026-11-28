#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 04_start_at_boot_on.sh — Bluetooth starts by itself at every boot
#
# What for    the service is enabled (systemd: systemctl enable · openrc: rc-update add)
# How         bash app_util/bluetooth/power/04_start_at_boot_on.sh   (asks your sudo password inside the run)
# Safe        twice: already on → "nothing to do"
# Test        bash app_util/bluetooth/power/test_power.sh             (fakes only)
# Story       PCMAKER-53 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
source "$(cd "$(dirname "$0")" && pwd)/../lib/bluetooth_common.sh"
source "$(cd "$(dirname "$0")" && pwd)/power.sh"
bt_start "$@"
bt_environment

if bt_service_enabled; then bt_say ok "✓ nothing to do — Bluetooth already starts at boot"; exit 0; fi
bt_do_action service.boot_on bluetooth && bt_say ok "✓ Bluetooth starts at every boot"
