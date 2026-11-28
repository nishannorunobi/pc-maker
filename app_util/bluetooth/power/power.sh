#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# power.sh — what the power/ scripts look at (sourced, never run)
#
# What for    bt_radio_blocked (0 = blocked) · bt_service_active · bt_service_enabled · bt_adapter_powered
# Story       PCMAKER-53 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────
bt_radio_blocked() {
    local d
    for d in "$BT_ROOT"/sys/class/rfkill/rfkill*; do
        [ -f "$d/type" ] && [ "$(cat "$d/type")" = "bluetooth" ] && [ "$(cat "$d/soft")" = "1" ] && return 0
    done
    return 1
}
bt_service_active() {
    if [ "$BT_INIT" = "openrc" ]; then bt_run rc-service bluetooth status; else bt_run systemctl is-active bluetooth; [ "$BT_OUT" = "active" ]; fi
}
bt_service_enabled() {
    if [ "$BT_INIT" = "openrc" ]; then bt_run rc-update show default; [[ "$BT_OUT" == *bluetooth* ]]
    else bt_run systemctl is-enabled bluetooth; [ "$BT_OUT" = "enabled" ]; fi
}
bt_adapter_powered() { bt_run bluetoothctl show; [[ "$BT_OUT" == *"Powered: yes"* ]]; }
