#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# test_open.sh — auto tests of app_util/bluetooth/open/ (open_bluetooth · open_sound_settings)
#
# How         bash app_util/bluetooth/open/test_open.sh
# Safe        a temp tree + fake programs first on PATH — the real systemctl / sudo / bluetoothctl are never called
# Story       PCMAKER-21 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────
STARTER="$0" exec python3 -u "$(dirname "$0")/test_open.py" "$@"
