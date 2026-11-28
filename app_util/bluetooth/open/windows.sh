#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# windows.sh — open a window detached (sourced by the open/ scripts, never run)
#
# What for    bt_open_window bluetooth|sound → the first program found on PATH, started detached
#             (it lives on after the script ends); its own messages go to a FILE
#             logs/…/open/<program>_window.log, never a pipe — an open window never hangs the script
# Windows     bluetooth  blueman-manager · gnome-control-center bluetooth · systemsettings kcm_bluetooth
#             sound      pavucontrol · gnome-control-center sound · systemsettings kcm_pulseaudio
#             a new desktop = one more line in BT_WINDOWS_<kind> below
# Story       PCMAKER-21 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────

BT_WINDOWS_bluetooth=("blueman-manager" "gnome-control-center bluetooth" "systemsettings kcm_bluetooth")
BT_WINDOWS_sound=("pavucontrol" "gnome-control-center sound" "systemsettings kcm_pulseaudio")
BT_INSTALL_HINT="install it: bash app_util/bluetooth/setup/install_bluetooth.sh   (story 2.3 — not built yet)"

bt_open_window() {     # bluetooth | sound → 0 opened · 1 none found
    local kind="$1" list cmd names=""
    if [ "$kind" = "bluetooth" ] && [ "$BT_INIT" = "systemd" ]; then
        bt_run systemctl is-active bluetooth
        [ "$BT_OUT" = "active" ] || bt_say warn "⚠ the bluetooth service is not running — run first: bash app_util/bluetooth/check/02_fix_bluetooth.sh"
    fi
    list="BT_WINDOWS_${kind}[@]"
    for cmd in "${!list}"; do
        names+="${names:+ · }${cmd%% *}"
        bt_have "${cmd%% *}" || continue
        local log="$BT_LOG_DIR/app_util/bluetooth/open/${cmd%% *}_window.log"
        mkdir -p "$(dirname "$log")"
        # shellcheck disable=SC2086   # "program arg" split on purpose
        setsid $cmd >> "$log" 2>&1 < /dev/null &
        bt_say ok "✓ opened $cmd   (its messages → $log)"
        if [ "$kind" = "bluetooth" ]; then
            bt_say info "pair: Search → pick the device → Pair → Trust → Connect · silent? bash app_util/bluetooth/open/02_open_sound_settings.sh"
        else
            bt_say info "Output Devices → the headphones · Configuration → High Fidelity (A2DP)"
        fi
        return 0
    done
    bt_say fail "✗ none of these found: $names — $BT_INSTALL_HINT"
    return 1
}
