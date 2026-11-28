#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 02_rename_adapter.sh — change the name other devices see for this PC
#
# What for    your phone / headphones list this PC by this name — asked inside the run
# How         bash app_util/bluetooth/adapter/02_rename_adapter.sh   (no sudo)
# Safe        empty answer or the same name → nothing changed
# Test        bash app_util/bluetooth/adapter/test_adapter.sh         (fakes only)
# Story       PCMAKER-61 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
source "$(cd "$(dirname "$0")" && pwd)/../lib/bluetooth_common.sh"
source "$(cd "$(dirname "$0")" && pwd)/../lib/devices_common.sh"
bt_start "$@"
bt_environment

bt_ready_or_stop
bt_run bluetoothctl show; now="$(sed -n 's/^[[:space:]]*Alias: //p' <<< "$BT_OUT" | head -n 1)"
bt_say info "now: $now"
bt_ask "new name (empty = keep):"
if [ -z "$ANSWER" ] || [ "$ANSWER" = "$now" ]; then bt_say ok "✓ nothing changed — the name stays: $now"; exit 0; fi
bt_run_live bluetoothctl system-alias "$ANSWER" && bt_say ok "✓ this PC is now seen as: $ANSWER"
