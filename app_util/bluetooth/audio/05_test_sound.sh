#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 05_test_sound.sh — play a short test sound on the current output
#
# What for    is the sound really coming from the headphones?
# How         bash app_util/bluetooth/audio/05_test_sound.sh   (no sudo)
# Safe        a 1-2 second sound, nothing else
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

bt_run pactl get-default-sink; [ "$BT_RC" = 0 ] && bt_say info "output now: $BT_OUT"
for f in "$BT_ROOT"/usr/share/sounds/freedesktop/stereo/complete.oga "$BT_ROOT"/usr/share/sounds/freedesktop/stereo/bell.oga; do
    [ -f "$f" ] && bt_have paplay && { bt_run_live paplay "$f" && { bt_say ok "✓ played — heard it in the headphones? if not: audio/01_headphone_as_output.sh"; exit 0; }; }
done
if bt_have speaker-test; then bt_run_live speaker-test -t sine -f 440 -l 1 -D pulse && { bt_say ok "✓ played a 440 Hz tone — heard it? if not: audio/01_headphone_as_output.sh"; exit 0; }; fi
bt_say fail "✗ no way to play a sound (paplay / speaker-test missing)"; exit 1
