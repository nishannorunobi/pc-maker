#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# test_audio.sh — auto tests of app_util/bluetooth/audio/
#
# Checks      S1 output → set-default-sink bluez + playing stream moved · S2 no headphones → how to connect ·
#             S3 hi-fi: call mode → a2dp-sink · twice → nothing · S4 PulseAudio name a2dp_sink · S5 with mic →
#             headset-head-unit · S6 no mic profile → says what it offers · S7 codec · S8 test sound ·
#             S9 volume sync PipeWire on/off + twice · S10 PulseAudio → not switchable · S11 no pactl · S12 scripts
# How         bash app_util/bluetooth/audio/test_audio.sh
# Safe        a fake PC with a fake pactl — no real sound setting changes, no sound plays
# Story       PCMAKER-77 · test item PCMAKER-80
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
source "$HERE/../lib/bluetooth_common.sh"
source "$HERE/../lib/fake_pc.sh"
bt_start "$@"
has() { [[ "$FAKE_OUT" == *"$1"* ]]; }
r() { "$@"; echo $?; }
SINK="bluez_output.AA_BB_CC_11_22_33.1"; CARD="bluez_card.AA_BB_CC_11_22_33"
card() { # active  profiles…  → a pactl list cards text
    local a="$1"; shift; local t="Card #1\n\tName: alsa_card.pci\n\tProfiles:\n\t\toutput:analog-stereo: Analog (x)\n\tActive Profile: output:analog-stereo\n\nCard #2\n\tName: $CARD\n\tProperties:\n\t\tdevice.description = \"Sony WH-1000XM4\"\n\t\tapi.bluez5.codec = \"aac\"\n\tProfiles:\n"
    for p in "$@"; do t+="\t\t$p: $p mode (sinks: 1, sources: 0, priority: 40, available: yes)\n"; done
    printf '%s' "$t\tActive Profile: $a\n"
}
ON=(service=enabled active=1 "sinks=alsa_output.pci-0000_00_1f.3.analog-stereo $SINK")
t_start "test_audio — app_util/bluetooth/audio/ on a fake PC"

fake_pc_new "${ON[@]}"; fake_run "$HERE/01_headphone_as_output.sh"
t_check "S1 output → pactl set-default-sink bluez_output… · the playing stream moved" \
    "$(r eval '[ $FAKE_RC = 0 ] && fake_called "pactl set-default-sink $SINK" && fake_called "pactl move-sink-input 7 $SINK" && has "1 playing stream"')"; fake_cleanup

fake_pc_new service=enabled active=1; fake_run "$HERE/01_headphone_as_output.sh"
t_check "S2 output: no Bluetooth output → 'connect the headphones: devices/02_connect_device.sh' · exit 1" "$(r eval '[ $FAKE_RC = 1 ] && has 02_connect_device.sh')"; fake_cleanup

fake_pc_new "${ON[@]}" "cards=$(card headset-head-unit a2dp-sink headset-head-unit off)"; fake_run "$HERE/02_headphone_hifi.sh"; a=$FAKE_RC; fake_run "$HERE/02_headphone_hifi.sh"
t_check "S3 hi-fi: call mode → pactl set-card-profile … a2dp-sink · twice → nothing to do" \
    "$(r eval '[ $a = 0 ] && fake_called "pactl set-card-profile $CARD a2dp-sink" && has "nothing to do"')"; fake_cleanup

fake_pc_new "${ON[@]}" "cards=$(card headset_head_unit a2dp_sink headset_head_unit off)"; fake_run "$HERE/02_headphone_hifi.sh"
t_check "S4 hi-fi on PulseAudio names → a2dp_sink" "$(r eval '[ $FAKE_RC = 0 ] && fake_called "pactl set-card-profile $CARD a2dp_sink"')"; fake_cleanup

fake_pc_new "${ON[@]}" "cards=$(card a2dp-sink a2dp-sink headset-head-unit off)"; fake_run "$HERE/03_headphone_with_mic.sh"
t_check "S5 with mic → pactl set-card-profile … headset-head-unit" "$(r eval '[ $FAKE_RC = 0 ] && fake_called "pactl set-card-profile $CARD headset-head-unit"')"; fake_cleanup

fake_pc_new "${ON[@]}" "cards=$(card a2dp-sink a2dp-sink off)"; fake_run "$HERE/03_headphone_with_mic.sh"
t_check "S6 with mic: no mic profile → '✗ … offers: a2dp-sink · off' · exit 1" "$(r eval '[ $FAKE_RC = 1 ] && has "offers: a2dp-sink · off"')"; fake_cleanup

fake_pc_new "${ON[@]}" "cards=$(card a2dp-sink a2dp-sink headset-head-unit off)"; fake_run "$HERE/04_show_codec.sh"
t_check "S7 codec → Sony · profile a2dp-sink · codec aac (alsa card not listed)" "$(r eval '[ $FAKE_RC = 0 ] && has "Sony WH-1000XM4" && has aac && ! has alsa_card')"; fake_cleanup

fake_pc_new "${ON[@]}"; mkdir -p "$FAKE/root/usr/share/sounds/freedesktop/stereo"; touch "$FAKE/root/usr/share/sounds/freedesktop/stereo/complete.oga"; fake_run "$HERE/05_test_sound.sh"; a=$FAKE_RC
rm "$FAKE/root/usr/share/sounds/freedesktop/stereo/complete.oga"; fake_run "$HERE/05_test_sound.sh"
t_check "S8 test sound → paplay complete.oga · no sound file → speaker-test 440 Hz" "$(r eval '[ $a = 0 ] && grep -q "^paplay .*complete.oga" "$FAKE/calls.log" && grep -q "^speaker-test -t sine -f 440" "$FAKE/calls.log"')"; fake_cleanup

fake_pc_new "${ON[@]}" audio=pipewire; f="$FAKE/.config/wireplumber/wireplumber.conf.d/51-pc-maker-bluetooth-volume.conf"
fake_run "$HERE/07_volume_sync_off.sh"; off="$(cat "$f")"; fake_run "$HERE/06_volume_sync_on.sh"; on="$(cat "$f")"; fake_run "$HERE/06_volume_sync_on.sh"
t_check "S9 PipeWire volume sync off → hw-volume false · on → true · restart wireplumber · twice → nothing" \
    "$(r eval '[[ "$off" == *"= false"* ]] && [[ "$on" == *"= true"* ]] && fake_called "systemctl --user restart wireplumber" && has "nothing to do"')"; fake_cleanup

fake_pc_new "${ON[@]}"; fake_run "$HERE/06_volume_sync_on.sh"
t_check "S10 PulseAudio → '⚠ only on PipeWire' · nothing written · exit 0" "$(r eval '[ $FAKE_RC = 0 ] && has "only be switched on PipeWire" && [ ! -d "$FAKE/.config/wireplumber" ]')"; fake_cleanup

fake_pc_new "${ON[@]}" audio=none; fake_run "$HERE/01_headphone_as_output.sh"
t_check "S11 no pactl → '✗ pactl not found — install …' · exit 1" "$(r eval '[ $FAKE_RC = 1 ] && has "pactl not found"')"; fake_cleanup

t_scripts_ok "$HERE" "S12"
t_done
