#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 02_headphone_hifi.sh — best sound quality for music and videos (A2DP — no microphone)
#
# What for    the headphones sound flat or tinny (they are in call mode): switch them to High Fidelity
# How         bash app_util/bluetooth/audio/02_headphone_hifi.sh   (no sudo)
# Safe        already hi-fi → "nothing to do"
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
bt_set_profile '^a2dp' "High Fidelity (A2DP)"
