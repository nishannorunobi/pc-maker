#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 06_block_radio.sh — block the Bluetooth radio (rfkill — like airplane mode for Bluetooth only)
#
# What for    no Bluetooth signal at all until unblocked (power/07_unblock_radio.sh)
# How         bash app_util/bluetooth/power/06_block_radio.sh   (asks your sudo password inside the run)
# Safe        twice: already blocked → "nothing to do"
# Test        bash app_util/bluetooth/power/test_power.sh             (fakes only)
# Story       PCMAKER-53 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
source "$(cd "$(dirname "$0")" && pwd)/../lib/bluetooth_common.sh"
source "$(cd "$(dirname "$0")" && pwd)/power.sh"
bt_start "$@"
bt_environment

if bt_radio_blocked; then bt_say ok "✓ nothing to do — the radio is already blocked"; exit 0; fi
bt_do_action rfkill.block bluetooth && bt_say ok "✓ radio blocked · unblock: bash app_util/bluetooth/power/07_unblock_radio.sh"
