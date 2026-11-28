#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 04_show_codec.sh — which profile and codec the Bluetooth sound uses now (looks only)
#
# What for    SBC · AAC · aptX · LDAC … and hi-fi or call mode — why it sounds the way it does
# How         bash app_util/bluetooth/audio/04_show_codec.sh   (no sudo)
# Safe        changes nothing
# Test        bash app_util/bluetooth/audio/test_audio.sh             (fakes only)
# Story       PCMAKER-77 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
source "$(cd "$(dirname "$0")" && pwd)/../lib/bluetooth_common.sh"
source "$(cd "$(dirname "$0")" && pwd)/../lib/devices_common.sh"
source "$(cd "$(dirname "$0")" && pwd)/audio.sh"
bt_start "$@"
bt_environment
bt_audio_ready

bt_bluez_cards
[ ${#CARDS[@]} -gt 0 ] || { bt_say warn "⚠ no Bluetooth sound device connected — connect: bash app_util/bluetooth/devices/02_connect_device.sh"; exit 0; }
bt_title "Bluetooth sound now"
for c in "${CARDS[@]}"; do
    IFS='|' read -r card desc active codec profs <<< "$c"
    printf '  %s%s%s\n    profile  %s\n    codec    %s\n    offers   %s\n' "$BOLD" "${desc:-$card}" "$OFF" "$active" "${codec:-not reported (PulseAudio: SBC unless set)}" "${profs//,/ · }"
done
