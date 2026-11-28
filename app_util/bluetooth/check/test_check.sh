#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# test_check.sh — auto tests of app_util/bluetooth/check/ (status · fix · log · version)
#
# How         bash app_util/bluetooth/check/test_check.sh
# Safe        a temp tree + fake programs first on PATH — the real systemctl / sudo / bluetoothctl are never called
# Story       PCMAKER-21 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────
STARTER="$0" exec python3 -u "$(dirname "$0")/test_check.py" "$@"
