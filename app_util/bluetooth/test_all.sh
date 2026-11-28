#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# test_all.sh — every auto test of app_util/bluetooth/ in one run (parent: finds the children, runs each)
#
# What for    one PASS / FAIL for the whole Bluetooth folder — before a release, after a change, on main (3c)
# Runs        every <folder>/test_*.sh it finds (a new folder's test is picked up by itself) + test_environments.sh
# How         bash app_util/bluetooth/test_all.sh
# Safe        every child test uses fakes only — this PC is never changed
# Errors      exit 1 = at least one child FAILs (its name in the summary, its output above)
# Story       PCMAKER-117 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
source "$HERE/lib/bluetooth_common.sh"
bt_start "$@"
failed=(); count=0
for t in "$HERE"/*/test_*.sh "$HERE/test_environments.sh"; do
    [ -f "$t" ] || continue
    count=$((count + 1))
    BT_NO_MIRROR_LOG=1 bash "$t" || failed+=("${t#"$HERE"/}")
done
bt_title "test_all — app_util/bluetooth/"
if [ ${#failed[@]} -gt 0 ]; then bt_say fail "✗ FAIL — ${#failed[@]} of $count test files: ${failed[*]}"; exit 1; fi
bt_say ok "✓ PASS — all $count test files"
