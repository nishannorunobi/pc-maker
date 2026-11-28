#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 03_headphone_with_mic.sh — use the headphones' microphone — for calls (HSP/HFP, lower sound quality)
#
# What for    meetings and calls: the headset mic works; music sounds flatter — back: audio/02_headphone_hifi.sh
# How         bash app_util/bluetooth/audio/03_headphone_with_mic.sh   (no sudo)
# Safe        already in call mode → "nothing to do"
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

bt_pick_card "Bluetooth sound devices"
bt_set_profile '^(headset|handsfree)' "the microphone (headset / handsfree)"
