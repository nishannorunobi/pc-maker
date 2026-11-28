#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# fix_bluetooth.sh — fix Bluetooth on this PC with the fixes this project knows
#
# What for    headphones won't connect, no Bluetooth icon, "no adapter" … — runs the checks, and for each FAIL
#             the first matching line of known_fixes.conf (service on · radio unblock · driver · package …),
#             checks again after each fix, writes every try into app_util/bluetooth/FIX_LOG.md
# How         bash app_util/bluetooth/check/fix_bluetooth.sh         (asks your sudo password inside the run)
# Safe        twice: all PASS → "nothing to do" · a FAIL with no known fix → says so (bring it to Claude)
# Errors      exit 0 = Bluetooth ready · exit 1 = something still FAILs (the screen says what)
# New fix     one line in check/known_fixes.conf — no code change
# Test        bash app_util/bluetooth/check/test_check.sh            (fakes only)
# Story       PCMAKER-21 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────
STARTER="$0" exec python3 -u "$(dirname "$0")/check.py" fix "$@"
