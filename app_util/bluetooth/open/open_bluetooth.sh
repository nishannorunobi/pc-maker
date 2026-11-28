#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# open_bluetooth.sh — open the Bluetooth window to pair and connect devices
#
# What for    pair headphones: Search → pick them → Pair → Trust → Connect
# Opens       Blueman · else GNOME / KDE Bluetooth settings — none → says which script installs it
# How         bash app_util/bluetooth/open/open_bluetooth.sh         (no sudo)
# Note        service not running → a ⚠ line: run check/fix_bluetooth.sh first
# Story       PCMAKER-21 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────
STARTER="$0" exec python3 -u "$(dirname "$0")/open.py" bluetooth "$@"
