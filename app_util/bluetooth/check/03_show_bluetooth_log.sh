#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 03_show_bluetooth_log.sh — the last messages of the bluetooth service and the kernel (looks only)
#
# What for    a FAIL without a known fix: what did bluetoothd / the btusb driver say this boot?
# How         bash app_util/bluetooth/check/03_show_bluetooth_log.sh    (no sudo)
# Errors      a log you may not read → shown as it is + a ⚠ line (group adm / systemd-journal)
# Story       PCMAKER-21 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
source "$(cd "$(dirname "$0")" && pwd)/../lib/bluetooth_common.sh"
bt_start "$@"

bt_environment
bt_title "bluetooth service — last 40 lines (this boot)"
if [ "$BT_INIT" = "systemd" ]; then
    bt_run journalctl -b -u bluetooth -n 40 --no-pager; rc1=$BT_RC
else
    rc1=1; BT_OUT="openrc: see /var/log/messages"
fi
echo "$BT_OUT"

bt_title "kernel — Bluetooth lines (this boot)"
bt_run journalctl -k -b --no-pager || bt_run dmesg
rc2=$BT_RC
if [ "$rc2" = 0 ]; then
    lines="$(grep -iE 'bluetooth|btusb|btintel|btrtl|btbcm|btmtk' <<< "$BT_OUT" | tail -n 30)"
    echo "${lines:-(no Bluetooth lines)}"
else
    echo "$BT_OUT"
fi
if [ "$rc1" != 0 ] || [ "$rc2" != 0 ]; then
    bt_say warn "⚠ some logs need more rights — you are not in the 'adm' / 'systemd-journal' group"
fi
