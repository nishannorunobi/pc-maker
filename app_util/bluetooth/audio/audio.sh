#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# audio.sh — Bluetooth sound helpers for the audio/ scripts (sourced, never run)
#
# What for    bt_audio_ready        pactl there (PulseAudio or PipeWire's pulse) — else how to install, exit 1
#             bt_bluez_sinks        → PICK_LINES[] "sink|sink"  of the Bluetooth outputs
#             bt_bluez_cards        → CARDS[] "card|description|active profile|codec|profile,profile,…"
#             bt_pick_card "title"  one card → taken · several → you pick → CARD CARD_DESC CARD_ACTIVE CARD_PROFILES
#             bt_set_profile "regex" "what"   the first profile of the card matching the regex → set it
# Story       PCMAKER-77 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────

bt_audio_ready() {
    bt_have pactl && return 0
    bt_say fail "✗ pactl not found — install it: bash app_util/bluetooth/setup/01_install_bluetooth.sh (or the package pulseaudio-utils)"
    exit 1
}

bt_bluez_sinks() {
    PICK_LINES=()
    local id name rest
    bt_run pactl list short sinks
    while read -r id name rest; do [[ "$name" == bluez* ]] && PICK_LINES+=("$name|$name"); done <<< "$BT_OUT"
}

bt_bluez_cards() {
    CARDS=()
    bt_run pactl list cards
    local line
    while IFS= read -r line; do [ -n "$line" ] && CARDS+=("$line"); done < <(awk '
        function out() { if (name ~ /^bluez/) print name "|" desc "|" active "|" codec "|" profs }
        /^Card #/ { out(); name = desc = active = codec = profs = ""; inprof = 0; next }
        /^\tName: /            { name = substr($0, 8) }
        /device.description = / { d = $0; sub(/.*= "/, "", d); sub(/"$/, "", d); desc = d }
        /(api.bluez5.codec|bluetooth.codec) = / { c = $0; sub(/.*= "/, "", c); sub(/"$/, "", c); codec = c }
        /^\tProfiles:/         { inprof = 1; next }
        /^\tActive Profile: /  { active = substr($0, 18); inprof = 0; next }
        /^\t[A-Z]/             { inprof = 0 }
        inprof && /^\t\t[^ ]+: / { p = $1; sub(/:$/, "", p); profs = profs (profs ? "," : "") p }
        END { out() }' <<< "$BT_OUT")
}

bt_pick_card() {
    bt_bluez_cards
    PICK_LINES=()
    local c
    for c in "${CARDS[@]}"; do PICK_LINES+=("${c%%|*}|$(cut -d'|' -f2 <<< "$c")"); done
    bt_pick_or_stop "$1" "no Bluetooth sound device connected — connect it: bash app_util/bluetooth/devices/02_connect_device.sh"
    for c in "${CARDS[@]}"; do
        [ "${c%%|*}" = "$PICK_MAC" ] || continue
        CARD="$PICK_MAC"; CARD_DESC="$(cut -d'|' -f2 <<< "$c")"; CARD_ACTIVE="$(cut -d'|' -f3 <<< "$c")"; CARD_PROFILES="$(cut -d'|' -f5 <<< "$c")"
    done
}

bt_set_profile() { # regex  "what" → 0 set (or already)
    local p want=""
    IFS=',' read -ra profs <<< "$CARD_PROFILES"
    for p in "${profs[@]}"; do [[ "$p" =~ $1 ]] && { want="$p"; break; }; done
    if [ -z "$want" ]; then bt_say fail "✗ $CARD_DESC has no $2 profile (it offers: ${CARD_PROFILES//,/ · })"; return 1; fi
    if [ "$CARD_ACTIVE" = "$want" ]; then bt_say ok "✓ nothing to do — $CARD_DESC already uses $2 ($want)"; return 0; fi
    bt_run_live pactl set-card-profile "$CARD" "$want" && bt_say ok "✓ $CARD_DESC now uses $2 ($want)"
}
