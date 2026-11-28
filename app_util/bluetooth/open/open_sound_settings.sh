#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# open_sound_settings.sh — open the sound settings to send sound to the headphones
#
# What for    connected but silent: choose the headphones as output · profile High Fidelity (A2DP)
# Opens       pavucontrol · else GNOME / KDE sound settings
# How         bash app_util/bluetooth/open/open_sound_settings.sh    (no sudo)
# Story       PCMAKER-21 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────
STARTER="$0" exec python3 -u "$(dirname "$0")/open.py" sound "$@"
