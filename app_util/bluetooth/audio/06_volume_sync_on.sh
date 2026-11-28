#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 06_volume_sync_on.sh — headphone volume buttons move the PC volume (PipeWire)
#
# What for    one volume: the buttons on the headphones and the PC slider are the same (absolute volume)
# How         bash app_util/bluetooth/audio/06_volume_sync_on.sh   (no sudo)
# Safe        twice: already on → "nothing to do" · PulseAudio → says it cannot be switched there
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

CONF="$HOME/.config/wireplumber/wireplumber.conf.d/51-pc-maker-bluetooth-volume.conf"
WANT='monitor.bluez.properties = { bluez5.enable-hw-volume = true }'
if [ "$BT_AUDIO" != "pipewire" ]; then bt_say warn "⚠ this PC uses PulseAudio — volume sync can only be switched on PipeWire; nothing changed"; exit 0; fi
if [ -f "$CONF" ] && [ "$(cat "$CONF")" = "$WANT" ]; then bt_say ok "✓ nothing to do — volume sync is already on"; exit 0; fi
mkdir -p "$(dirname "$CONF")" && echo "$WANT" > "$CONF"
bt_run_live systemctl --user restart wireplumber
bt_say ok "✓ volume sync on ($CONF) · reconnect the headphones once: devices/05_disconnect_device.sh + 02_connect_device.sh"
