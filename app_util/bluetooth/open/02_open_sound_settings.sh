#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 02_open_sound_settings.sh — open the sound settings to send sound to the headphones
#
# What for    connected but silent: choose the headphones as output · profile High Fidelity (A2DP)
# Opens       pavucontrol · else GNOME / KDE sound settings
# How         bash app_util/bluetooth/open/02_open_sound_settings.sh    (no sudo)
# Story       PCMAKER-21 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
source "$(cd "$(dirname "$0")" && pwd)/../lib/bluetooth_common.sh"
source "$(cd "$(dirname "$0")" && pwd)/windows.sh"
bt_start "$@"

bt_environment
bt_open_window sound
