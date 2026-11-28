#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# test_bluetooth_common.sh — auto tests of app_util/bluetooth/lib/ (environment detection · fix actions per environment)
#
# How         bash app_util/bluetooth/lib/test_bluetooth_common.sh
# Safe        a temp tree + fake programs first on PATH — the real systemctl / sudo / bluetoothctl are never called
# Story       PCMAKER-21 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────
STARTER="$0" exec python3 -u "$(dirname "$0")/test_bluetooth_common.py" "$@"
