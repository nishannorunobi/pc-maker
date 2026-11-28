#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 09_use_adapter.sh — choose which adapter to use when the PC has several (built-in + USB dongle)
#
# What for    the chosen one is powered on, every other one off — so every script uses the chosen one
# How         bash app_util/bluetooth/adapter/09_use_adapter.sh   (asks your sudo password inside the run)
# Safe        one adapter → "nothing to choose"
# Test        bash app_util/bluetooth/adapter/test_adapter.sh         (fakes only)
# Story       PCMAKER-61 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
source "$(cd "$(dirname "$0")" && pwd)/../lib/bluetooth_common.sh"
source "$(cd "$(dirname "$0")" && pwd)/../lib/devices_common.sh"
bt_start "$@"
bt_environment

PICK_LINES=()
for d in "$BT_ROOT"/sys/class/bluetooth/hci*; do
    [ -e "$d" ] || continue; h="$(basename "$d")"; addr=""
    bt_have hciconfig && { bt_run hciconfig "$h"; addr="$(sed -n 's/.*BD Address: \([0-9A-F:]*\).*/\1/p' <<< "$BT_OUT")"; }
    PICK_LINES+=("$h|$h ${addr:+($addr)}")
done
[ ${#PICK_LINES[@]} -gt 0 ] || { bt_say fail "✗ no adapter found — run: bash app_util/bluetooth/check/02_fix_bluetooth.sh"; exit 1; }
[ ${#PICK_LINES[@]} -gt 1 ] || { bt_say ok "✓ nothing to choose — only one adapter: ${PICK_LINES[0]#*|}"; exit 0; }
bt_pick "Adapters on this PC"
rc=0
for line in "${PICK_LINES[@]}"; do
    h="${line%%|*}"; st=off; [ "$h" = "$PICK_MAC" ] && st=on
    bt_run_live --sudo btmgmt --index "${h#hci}" power $st || rc=1
done
[ $rc = 0 ] && bt_say ok "✓ using $PICK_NAME — the others are off" || bt_say fail "✗ something failed (shown above)"
exit $rc
