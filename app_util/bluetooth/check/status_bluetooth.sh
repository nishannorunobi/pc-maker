#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# status_bluetooth.sh — is Bluetooth ready on this PC? (looks only, changes nothing)
#
# What for    one look: adapter · driver · radio (rfkill) · package · start at boot · service ·
#             adapter power · audio — each PASS / FAIL / SKIP, a FAIL says what to run
# How         bash app_util/bluetooth/check/status_bluetooth.sh      (no sudo)
# Errors      exit 0 = Bluetooth ready · exit 1 = something FAILs → bash app_util/bluetooth/check/fix_bluetooth.sh
# Test        bash app_util/bluetooth/check/test_check.sh            (fakes only)
# Story       PCMAKER-21 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────
STARTER="$0" exec python3 -u "$(dirname "$0")/check.py" status "$@"
