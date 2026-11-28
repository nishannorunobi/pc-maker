#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 01_open_bluetooth.sh — open the Bluetooth window to pair and connect devices
#
# What for    pair headphones: Search → pick them → Pair → Trust → Connect
# Opens       Blueman · else GNOME / KDE Bluetooth settings — none → says which script installs it
# How         bash app_util/bluetooth/open/01_open_bluetooth.sh         (no sudo)
# Note        service not running → a ⚠ line: run check/02_fix_bluetooth.sh first
# Story       PCMAKER-21 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
source "$(cd "$(dirname "$0")" && pwd)/../lib/bluetooth_common.sh"
source "$(cd "$(dirname "$0")" && pwd)/windows.sh"
bt_start "$@"

bt_environment
bt_open_window bluetooth
