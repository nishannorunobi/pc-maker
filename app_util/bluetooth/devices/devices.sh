#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# devices.sh — pair · connect helpers (sourced by the devices/ scripts, never run)
#
# What for    bt_ready_or_stop   service running + adapter on — else: what to run, exit 1
#             bt_info MAC        → INFO_NAME INFO_ICON INFO_PAIRED INFO_TRUSTED INFO_CONNECTED (yes|no)
#             bt_pick "title"    numbered list of PICK_LINES[] ("MAC|name") → you type a number → PICK_MAC PICK_NAME
#             bt_save_device     one line per device in devices.conf (same MAC → the line is replaced)
#             bt_connect MAC     connect (Busy → wait + try again) → check it is really connected
# File        devices/devices.conf — name | MAC | kind — written by 01_pair_device.sh, git-ignored
#             (device addresses stay off the public repo)
# Story       PCMAKER-29 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────

BT_DEVICES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BT_DEVICES_CONF="${BT_DEVICES_CONF:-$BT_DEVICES_DIR/devices.conf}"

bt_ready_or_stop() {
    local ok=yes
    if [ "$BT_INIT" = "systemd" ]; then
        bt_run systemctl is-active bluetooth; [ "$BT_OUT" = "active" ] || ok=no
    fi
    if [ $ok = yes ]; then
        bt_run bluetoothctl show; [[ "$BT_OUT" == *"Powered: yes"* ]] || ok=no
    fi
    if [ $ok = no ]; then
        bt_say fail "✗ Bluetooth is not ready (service off or adapter off) — run first:"
        bt_say info "bash app_util/bluetooth/check/02_fix_bluetooth.sh"
        exit 1
    fi
}

bt_info() {
    INFO_NAME=""; INFO_ICON=""; INFO_PAIRED=no; INFO_TRUSTED=no; INFO_CONNECTED=no
    bt_run bluetoothctl info "$1" || return 1
    local line
    while IFS= read -r line; do
        line="${line#"${line%%[![:space:]]*}"}"
        case "$line" in
            "Name: "*)      INFO_NAME="${line#Name: }" ;;
            "Icon: "*)      INFO_ICON="${line#Icon: }" ;;
            "Paired: "*)    INFO_PAIRED="${line#Paired: }" ;;
            "Trusted: "*)   INFO_TRUSTED="${line#Trusted: }" ;;
            "Connected: "*) INFO_CONNECTED="${line#Connected: }" ;;
        esac
    done <<< "$BT_OUT"
}

bt_pick() {        # "title" — PICK_LINES[] = "MAC|name" → PICK_MAC PICK_NAME · 3 wrong answers → exit 1
    local i n answer
    bt_title "$1"
    for i in "${!PICK_LINES[@]}"; do
        printf '  %s%2d%s  %-32s %s%s%s\n' "$BOLD" $((i + 1)) "$OFF" "${PICK_LINES[$i]#*|}" "$DIM" "${PICK_LINES[$i]%%|*}" "$OFF"
    done
    for n in 1 2 3; do
        printf '\n  which one? (number) '
        read -r answer || answer=""
        echo
        if [[ "$answer" =~ ^[0-9]+$ ]] && [ "$answer" -ge 1 ] && [ "$answer" -le ${#PICK_LINES[@]} ]; then
            PICK_MAC="${PICK_LINES[$((answer - 1))]%%|*}"; PICK_NAME="${PICK_LINES[$((answer - 1))]#*|}"
            return 0
        fi
        bt_say warn "⚠ '$answer' is not a number from the list (1–${#PICK_LINES[@]})"
    done
    bt_say fail "✗ no device chosen — run the script again"
    exit 1
}

bt_save_device() { # name MAC kind → devices.conf (one line per MAC)
    if [ ! -f "$BT_DEVICES_CONF" ]; then
        printf '# devices.conf — your Bluetooth devices (written by devices/01_pair_device.sh, git-ignored)\n#   name | MAC | kind\n' > "$BT_DEVICES_CONF"
    fi
    local tmp; tmp="$(mktemp)"
    grep -vF "| $2 |" "$BT_DEVICES_CONF" > "$tmp"
    printf '%s | %s | %s\n' "$1" "$2" "${3:-unknown}" >> "$tmp"
    cat "$tmp" > "$BT_DEVICES_CONF"; rm -f "$tmp"
    bt_say ok "✓ saved in devices/devices.conf — next time: bash app_util/bluetooth/devices/02_connect_device.sh"
}

bt_connect() {     # MAC → 0 connected
    bt_info "$1"
    if [ "$INFO_CONNECTED" = "yes" ]; then bt_say ok "✓ ${INFO_NAME:-$1} is already connected"; return 0; fi
    bt_run_live_retry bluetoothctl connect "$1"
    bt_info "$1"
    if [ "$INFO_CONNECTED" = "yes" ]; then
        bt_say ok "✓ connected: ${INFO_NAME:-$1} — play some sound"
        bt_say info "no sound? bash app_util/bluetooth/open/02_open_sound_settings.sh"
        return 0
    fi
    bt_say fail "✗ not connected: ${INFO_NAME:-$1}"
    bt_say info "try: headphones on + close by · not connected to a phone right now · then run this script again"
    return 1
}
