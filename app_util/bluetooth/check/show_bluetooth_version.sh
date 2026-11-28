#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# show_bluetooth_version.sh — bluez · kernel · adapter · driver · package versions (looks only)
#
# What for    what this PC runs — to compare two PCs or to tell Claude
# How         bash app_util/bluetooth/check/show_bluetooth_version.sh   (no sudo)
# Story       PCMAKER-21 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────
STARTER="$0" exec python3 -u "$(dirname "$0")/check.py" version "$@"
