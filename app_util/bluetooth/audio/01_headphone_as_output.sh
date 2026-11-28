#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 01_headphone_as_output.sh — send the sound to the Bluetooth headphones
#
# What for    connected but the sound still comes from the speakers: the headphones become the output and what plays now moves over
# How         bash app_util/bluetooth/audio/01_headphone_as_output.sh   (no sudo)
# Safe        twice: the same output again · no headphones connected → says how to connect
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

bt_bluez_sinks
bt_pick_or_stop "Bluetooth outputs" "no Bluetooth sound output — connect the headphones: bash app_util/bluetooth/devices/02_connect_device.sh"
bt_run_live pactl set-default-sink "$PICK_MAC" || { bt_say fail "✗ could not switch the output (shown above)"; exit 1; }
bt_run pactl list short sink-inputs
moved=0
while read -r id _; do [ -n "$id" ] && { bt_run pactl move-sink-input "$id" "$PICK_MAC" && moved=$((moved + 1)); }; done <<< "$BT_OUT"
bt_say ok "✓ sound → $PICK_MAC ($moved playing stream(s) moved) · test: bash app_util/bluetooth/audio/05_test_sound.sh"
