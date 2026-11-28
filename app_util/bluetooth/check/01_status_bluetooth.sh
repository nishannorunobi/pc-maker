#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 01_status_bluetooth.sh — is Bluetooth ready on this PC? (looks only, changes nothing)
#
# What for    one look: adapter · driver · radio (rfkill) · package · start at boot · service ·
#             adapter power · audio — each PASS / FAIL / SKIP, a FAIL says what to run
# How         bash app_util/bluetooth/check/01_status_bluetooth.sh      (no sudo)
# Errors      exit 0 = Bluetooth ready · exit 1 = something FAILs → bash app_util/bluetooth/check/02_fix_bluetooth.sh
# Test        bash app_util/bluetooth/check/test_check.sh            (fakes only)
# Story       PCMAKER-21 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
source "$(cd "$(dirname "$0")" && pwd)/../lib/bluetooth_common.sh"
source "$(cd "$(dirname "$0")" && pwd)/checks.sh"
bt_start "$@"

bt_environment
bt_check_all
bt_show
