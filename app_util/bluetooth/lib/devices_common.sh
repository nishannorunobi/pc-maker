#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# devices_common.sh — device helpers every folder shares (sourced, never run; needs bluetooth_common.sh)
#
# What for    bt_ready_or_stop        service running + adapter on — else: what to run, exit 1
#             bt_info MAC             → INFO_NAME INFO_ICON INFO_KIND INFO_PAIRED INFO_TRUSTED INFO_CONNECTED
#                                       INFO_BLOCKED INFO_BATTERY (yes|no · kind = audio|input|phone|other)
#             bt_known_devices state kind   → PICK_LINES[] "MAC|name" of the devices bluetoothctl knows
#                                       state = any|paired|connected · kind = any|audio|input|phone
#             bt_pick "title"         numbered PICK_LINES → you type a number → PICK_MAC PICK_NAME (3 tries)
#             bt_pick_or_stop "title" "none text"   one → taken · several → bt_pick · none → the text, exit 1
#             bt_ask "question"       → ANSWER (what you typed)
#             bt_confirm "what"       you type yes → go on · anything else → "nothing changed", exit 0
#             bt_save_device · bt_forget_saved   devices/devices.conf (name | MAC | kind), git-ignored
#             bt_connect MAC          connect (Busy → wait + try again) → check it is really connected
#             bt_pair_flow kind agent "title"   pairing mode → scan → pick → pair · trust · save · connect
# Story       PCMAKER-29 (pair · connect) · moved to lib/ so devices/ input/ files/ network/ share it
# ─────────────────────────────────────────────────────────────────────────────

BT_DEVICES_CONF="${BT_DEVICES_CONF:-$BT_DIR/devices/devices.conf}"
BT_SCAN_SECONDS="${BT_SCAN_SECONDS:-15}"

bt_ready_or_stop() {
    local ok=yes
    if [ "$BT_INIT" = "systemd" ]; then bt_run systemctl is-active bluetooth; [ "$BT_OUT" = "active" ] || ok=no; fi
    if [ $ok = yes ]; then bt_run bluetoothctl show; [[ "$BT_OUT" == *"Powered: yes"* ]] || ok=no; fi
    if [ $ok = no ]; then
        bt_say fail "✗ Bluetooth is not ready (service off or adapter off) — run first:"
        bt_say info "bash app_util/bluetooth/check/02_fix_bluetooth.sh"
        exit 1
    fi
}

bt_info() {
    INFO_NAME=""; INFO_ICON=""; INFO_KIND=other; INFO_PAIRED=no; INFO_TRUSTED=no; INFO_CONNECTED=no
    INFO_BLOCKED=no; INFO_BATTERY=""
    bt_run bluetoothctl info "$1" || return 1
    local line
    while IFS= read -r line; do
        line="${line#"${line%%[![:space:]]*}"}"
        case "$line" in
            "Name: "*)      INFO_NAME="${line#Name: }" ;;
            "Icon: "*)      INFO_ICON="${line#Icon: }" ;;
            "Paired: "*)    INFO_PAIRED="${line#Paired: }" ;;
            "Trusted: "*)   INFO_TRUSTED="${line#Trusted: }" ;;
            "Blocked: "*)   INFO_BLOCKED="${line#Blocked: }" ;;
            "Connected: "*) INFO_CONNECTED="${line#Connected: }" ;;
            "Battery Percentage: "*) INFO_BATTERY="${line##*(}"; INFO_BATTERY="${INFO_BATTERY%)*}" ;;
        esac
    done <<< "$BT_OUT"
    case "$INFO_ICON" in audio-*) INFO_KIND=audio ;; input-*) INFO_KIND=input ;; phone) INFO_KIND=phone ;; esac
    return 0
}

bt_known_devices() {   # state kind → PICK_LINES[]
    PICK_LINES=()
    local word mac name
    bt_run bluetoothctl devices
    local list="$BT_OUT"
    while read -r word mac name; do
        [ "$word" = "Device" ] && [ -n "$mac" ] || continue
        bt_info "$mac" || continue
        case "$1" in paired) [ "$INFO_PAIRED" = yes ] || continue ;; connected) [ "$INFO_CONNECTED" = yes ] || continue ;; esac
        [ "$2" = "any" ] || [ "$INFO_KIND" = "$2" ] || continue
        PICK_LINES+=("$mac|${INFO_NAME:-${name:-$mac}}")
    done <<< "$list"
}

bt_ask() {
    printf '\n  %s ' "$1"
    read -r ANSWER || ANSWER=""
    echo
}

bt_pick() {        # "title" — PICK_LINES[] = "MAC|name" → PICK_MAC PICK_NAME · 3 wrong answers → exit 1
    local i n
    bt_title "$1"
    for i in "${!PICK_LINES[@]}"; do
        printf '  %s%2d%s  %-32s %s%s%s\n' "$BOLD" $((i + 1)) "$OFF" "${PICK_LINES[$i]#*|}" "$DIM" "${PICK_LINES[$i]%%|*}" "$OFF"
    done
    for n in 1 2 3; do
        bt_ask "which one? (number)"
        if [[ "$ANSWER" =~ ^[0-9]+$ ]] && [ "$ANSWER" -ge 1 ] && [ "$ANSWER" -le ${#PICK_LINES[@]} ]; then
            PICK_MAC="${PICK_LINES[$((ANSWER - 1))]%%|*}"; PICK_NAME="${PICK_LINES[$((ANSWER - 1))]#*|}"
            return 0
        fi
        bt_say warn "⚠ '$ANSWER' is not a number from the list (1–${#PICK_LINES[@]})"
    done
    bt_say fail "✗ nothing chosen — run the script again"
    exit 1
}

bt_pick_or_stop() {    # "title" "text when the list is empty"
    if [ ${#PICK_LINES[@]} = 0 ]; then bt_say fail "✗ $2"; exit 1; fi
    if [ ${#PICK_LINES[@]} = 1 ]; then PICK_MAC="${PICK_LINES[0]%%|*}"; PICK_NAME="${PICK_LINES[0]#*|}"; return 0; fi
    bt_pick "$1"
}

bt_confirm() {     # "what will happen" → you type yes, or nothing changes
    bt_say warn "⚠ $1"
    bt_ask "type yes to go on (anything else = stop):"
    if [ "$ANSWER" != "yes" ]; then bt_say info "nothing changed"; exit 0; fi
}

bt_save_device() { # name MAC kind → devices.conf (one line per MAC)
    mkdir -p "$(dirname "$BT_DEVICES_CONF")"
    [ -f "$BT_DEVICES_CONF" ] || printf '# devices.conf — your Bluetooth devices (written by the pair scripts, git-ignored)\n#   name | MAC | kind\n' > "$BT_DEVICES_CONF"
    local tmp; tmp="$(mktemp)"
    grep -vF "| $2 |" "$BT_DEVICES_CONF" > "$tmp"
    printf '%s | %s | %s\n' "$1" "$2" "${3:-other}" >> "$tmp"
    cat "$tmp" > "$BT_DEVICES_CONF"; rm -f "$tmp"
    bt_say ok "✓ saved in devices/devices.conf"
}

bt_forget_saved() {    # MAC → its devices.conf line removed
    [ -f "$BT_DEVICES_CONF" ] || return 0
    local tmp; tmp="$(mktemp)"
    grep -vF "| $1 |" "$BT_DEVICES_CONF" > "$tmp"; cat "$tmp" > "$BT_DEVICES_CONF"; rm -f "$tmp"
}

bt_saved_devices() {   # kind → PICK_LINES[] from devices.conf (kind any = all)
    PICK_LINES=()
    [ -f "$BT_DEVICES_CONF" ] || return 0
    local name mac kind
    while IFS='|' read -r name mac kind; do
        [[ "$name" =~ ^[[:space:]]*(#|$) ]] && continue
        mac="${mac//[[:space:]]/}"; kind="${kind//[[:space:]]/}"; name="${name%"${name##*[![:space:]]}"}"
        [ -n "$mac" ] || continue
        [ "$1" = "any" ] || [ "$kind" = "$1" ] || continue
        PICK_LINES+=("$mac|$name")
    done < "$BT_DEVICES_CONF"
}

bt_connect() {     # MAC → 0 connected
    bt_info "$1"
    if [ "$INFO_CONNECTED" = "yes" ]; then bt_say ok "✓ ${INFO_NAME:-$1} is already connected"; return 0; fi
    bt_run_live_retry bluetoothctl connect "$1"
    bt_info "$1"
    if [ "$INFO_CONNECTED" = "yes" ]; then
        bt_say ok "✓ connected: ${INFO_NAME:-$1}"
        [ "$INFO_KIND" = "audio" ] && bt_say info "play some sound · no sound? bash app_util/bluetooth/audio/01_headphone_as_output.sh"
        return 0
    fi
    bt_say fail "✗ not connected: ${INFO_NAME:-$1}"
    bt_say info "try: the device on + close by · not connected to a phone right now · then run this script again"
    return 1
}

bt_pair_flow() {   # kind (any|input) · agent (NoInputNoOutput|KeyboardDisplay) · "title"
    bt_ready_or_stop
    bt_title "$3"
    bt_say info "put the device in pairing mode now (headphones: hold power until the light flashes · keyboard/mouse: its pair button)"
    printf '  then press Enter '; read -r _ || true; echo

    bt_title "Looking for devices (${BT_SCAN_SECONDS} s)"
    bt_run_live bluetoothctl --timeout "$BT_SCAN_SECONDS" scan on
    bt_known_devices any "$1"
    [ ${#PICK_LINES[@]} -gt 0 ] || { bt_say fail "✗ no device found — is it in pairing mode and close by? run this script again"; exit 1; }
    bt_pick "Devices found"

    bt_title "Pair · trust · connect: $PICK_NAME"
    bt_info "$PICK_MAC"
    if [ "$INFO_PAIRED" = "yes" ]; then
        bt_say ok "✓ already paired — pairing skipped"
    else
        [ "$2" = "KeyboardDisplay" ] && bt_say info "a keyboard may show a code below: type it ON THE KEYBOARD, then Enter"
        bt_run_live_retry bluetoothctl --agent "$2" pair "$PICK_MAC"
        bt_info "$PICK_MAC"
        if [ "$INFO_PAIRED" != "yes" ]; then
            bt_say fail "✗ pairing failed — pairing mode still on? (it switches off after a minute) → run this script again"
            exit 1
        fi
        bt_say ok "✓ paired"
    fi
    [ "$INFO_TRUSTED" = "yes" ] || bt_run_live bluetoothctl trust "$PICK_MAC"
    bt_save_device "${INFO_NAME:-$PICK_NAME}" "$PICK_MAC" "$INFO_KIND"
    bt_connect "$PICK_MAC"
}
