#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 08_auto_power_on_at_start.sh — the adapter powers on by itself when Bluetooth starts
#
# What for    /etc/bluetooth/main.conf [Policy] AutoEnable=true — a copy main.conf.bak_<date> is kept first; applies after power/03_restart_bluetooth.sh
# How         bash app_util/bluetooth/power/08_auto_power_on_at_start.sh   (asks your sudo password inside the run)
# Safe        twice: already set → "nothing to do"
# Test        bash app_util/bluetooth/power/test_power.sh             (fakes only)
# Story       PCMAKER-53 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
source "$(cd "$(dirname "$0")" && pwd)/../lib/bluetooth_common.sh"
source "$(cd "$(dirname "$0")" && pwd)/power.sh"
bt_start "$@"
bt_environment

conf="$BT_ROOT/etc/bluetooth/main.conf"
if [ -f "$conf" ] && awk '/^\[/{p=($0=="[Policy]")} p && /^[[:space:]]*AutoEnable[[:space:]]*=[[:space:]]*true/{f=1} END{exit !f}' "$conf"; then
    bt_say ok "✓ nothing to do — AutoEnable=true is already set"; exit 0
fi
tmp="$(mktemp)"
if [ ! -f "$conf" ]; then
    printf '[Policy]\nAutoEnable=true\n' > "$tmp"
elif grep -q '^\[Policy\]' "$conf"; then
    awk '/^\[/{p=($0=="[Policy]")} p && /^[#[:space:]]*AutoEnable[[:space:]]*=/{ if (!d) print "AutoEnable=true"; d=1; next }
         {print}' "$conf" > "$tmp"
    grep -q '^AutoEnable=true' "$tmp" || awk '{print} /^\[Policy\]/{print "AutoEnable=true"}' "$conf" > "$tmp"
else
    { cat "$conf"; printf '\n[Policy]\nAutoEnable=true\n'; } > "$tmp"
fi
rc=0
bt_run_live --sudo mkdir -p "$(dirname "$conf")" || rc=1
[ -f "$conf" ] && { bt_run_live --sudo cp "$conf" "$conf.bak_$(date +%Y-%m-%d_%H%M)" || rc=1; }
bt_run_live --sudo cp "$tmp" "$conf" || rc=1
rm -f "$tmp"
[ $rc = 0 ] && bt_say ok "✓ AutoEnable=true set · applies after: bash app_util/bluetooth/power/03_restart_bluetooth.sh" \
            || bt_say fail "✗ could not write $conf (shown above)"
exit $rc
