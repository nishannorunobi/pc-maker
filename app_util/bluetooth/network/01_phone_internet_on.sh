#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 01_phone_internet_on.sh — use your phone's internet over Bluetooth (tethering)
#
# What for    no Wi-Fi? the phone shares its mobile data: on the phone turn on 'Bluetooth tethering', then run this — the NetworkManager connection is made once, then reused
# How         bash app_util/bluetooth/network/01_phone_internet_on.sh   (no sudo)
# Safe        already on → "nothing to do" · the phone must be paired (devices/01_pair_device.sh)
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

bt_ready_or_stop
bt_known_devices paired phone
[ ${#PICK_LINES[@]} -gt 0 ] || bt_known_devices paired any
bt_pick_or_stop "Use the internet of" "no paired phone — pair it first: bash app_util/bluetooth/devices/01_pair_device.sh"
con="$PREFIX${PICK_MAC//:/}"
bt_run nmcli -t -f NAME connection show --active
if grep -qxF "$con" <<< "$BT_OUT"; then bt_say ok "✓ nothing to do — already using the internet of $PICK_NAME"; exit 0; fi
bt_run nmcli -t -f NAME connection show
if ! grep -qxF "$con" <<< "$BT_OUT"; then
    bt_run_live nmcli connection add type bluetooth con-name "$con" bt-type panu bluetooth.bdaddr "$PICK_MAC" || { bt_say fail "✗ could not make the connection (shown above)"; exit 1; }
fi
bt_say info "on the phone: Settings → Hotspot & tethering → Bluetooth tethering ON"
if bt_run_live nmcli connection up "$con"; then bt_say ok "✓ online through $PICK_NAME · off: network/02_phone_internet_off.sh"
else bt_say fail "✗ not connected (shown above) — is Bluetooth tethering on, on the phone? then run this again"; exit 1; fi
