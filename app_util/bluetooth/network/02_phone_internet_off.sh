#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 02_phone_internet_off.sh — stop using the phone's internet over Bluetooth
#
# What for    back to Wi-Fi / cable; the connection stays saved for next time (network/01_phone_internet_on.sh)
# How         bash app_util/bluetooth/network/02_phone_internet_off.sh   (no sudo)
# Safe        nothing on → "nothing to do"
# Test        bash app_util/bluetooth/network/test_network.sh         (fakes only)
# Story       PCMAKER-101 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
PREFIX="pc-maker-bt-"
source "$(cd "$(dirname "$0")" && pwd)/../lib/bluetooth_common.sh"
source "$(cd "$(dirname "$0")" && pwd)/../lib/devices_common.sh"
bt_start "$@"
bt_environment
bt_have nmcli || { bt_say fail "✗ nmcli (NetworkManager) not found — this needs NetworkManager"; exit 1; }

bt_run nmcli -t -f NAME connection show --active
active=(); while read -r n; do [[ "$n" == "$PREFIX"* ]] && active+=("$n"); done <<< "$BT_OUT"
[ ${#active[@]} -gt 0 ] || { bt_say ok "✓ nothing to do — the phone's internet is not in use"; exit 0; }
rc=0; for n in "${active[@]}"; do bt_run_live nmcli connection down "$n" || rc=1; done
[ $rc = 0 ] && bt_say ok "✓ phone internet off" || bt_say fail "✗ something failed (shown above)"
exit $rc
