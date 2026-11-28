#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# show_bluetooth_log.sh — the last messages of the bluetooth service and the kernel (looks only)
#
# What for    a FAIL without a known fix: what did bluetoothd / the btusb driver say this boot?
# How         bash app_util/bluetooth/check/show_bluetooth_log.sh    (no sudo)
# Errors      a log you may not read → shown as it is + a ⚠ line (group adm / systemd-journal)
# Story       PCMAKER-21 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────
STARTER="$0" exec python3 -u "$(dirname "$0")/check.py" log "$@"
