#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# test_bluetooth_common.sh — auto tests of app_util/bluetooth/lib/ (environment detection · fix actions)
#
# Checks      L1–L5 detect apt/dnf/pacman · systemd/openrc · PulseAudio/PipeWire · L6 nothing found →
#             defaults + one ⚠ each · L7 service.enable per init · L8 package.install per package manager ·
#             L9 audio package per audio stack · L10 unknown action refused · L11 every known_fixes.conf
#             action works on all 12 environments · L12 --help + bash -n
# How         bash app_util/bluetooth/lib/test_bluetooth_common.sh
# Safe        fake PCs (lib/fake_pc.sh) — this PC is never looked at or changed
# Errors      exit 1 = a test FAILs
# Story       PCMAKER-21 · test item PCMAKER-24
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
source "$HERE/bluetooth_common.sh"
source "$HERE/fake_pc.sh"
bt_start "$@"
r() { "$@"; echo $?; }

# a tiny script that prints what bt_environment found, run on the fake PC
DETECT="$(mktemp "${TMPDIR:-/tmp}/bt_detect_XXXX.sh")"
printf 'source %q\nbt_environment\necho "ENV=$BT_PKG $BT_INIT $BT_AUDIO $BT_OS"\n' "$HERE/bluetooth_common.sh" > "$DETECT"
detect() { fake_pc_new "$@"; fake_run "$DETECT"; FOUND="$(sed -n 's/^ENV=//p' <<< "$FAKE_OUT")"; fake_cleanup; }

t_start "test_bluetooth_common — app_util/bluetooth/lib/ on fake PCs"
detect;              t_check "L1 detect → apt · systemd · pulseaudio · Fake Linux 1.0" "$(r eval '[ "$FOUND" = "apt systemd pulseaudio Fake Linux 1.0" ]')"
detect pkg=dnf;      t_check "L2 detect → dnf" "$(r eval '[[ "$FOUND" == "dnf "* ]]')"
detect pkg=pacman;   t_check "L3 detect → pacman" "$(r eval '[[ "$FOUND" == "pacman "* ]]')"
detect init=openrc;  t_check "L4 detect → openrc" "$(r eval '[[ "$FOUND" == "apt openrc "* ]]')"
detect audio=pipewire; t_check "L5 detect → pipewire" "$(r eval '[[ "$FOUND" == "apt systemd pipewire "* ]]')"

fake_pc_new audio=none; rm "$FAKE/bin/apt-get"; rm -r "$FAKE/root/run/systemd"; fake_run "$DETECT"
t_check "L6 nothing found → defaults apt · systemd · pulseaudio + one ⚠ per fact, never stops" \
    "$(r eval '[[ "$FAKE_OUT" == *"ENV=apt systemd pulseaudio"* ]] && [ "$(grep -c "⚠" <<< "$FAKE_OUT")" = 3 ]')"
fake_cleanup; rm -f "$DETECT"

BT_PKG=apt BT_INIT=systemd BT_AUDIO=pulseaudio
a="$(bt_action_cmds service.enable bluetooth)"; BT_INIT=openrc; b="$(bt_action_cmds service.enable bluetooth)"; BT_INIT=systemd
t_check "L7 service.enable: systemd → systemctl enable --now · openrc → rc-update add + rc-service start" \
    "$(r eval '[ "$a" = "S systemctl enable --now bluetooth" ] && [ "$b" = $'"'"'S rc-update add bluetooth default\nS rc-service bluetooth start'"'"' ]')"
a="$(bt_action_cmds package.install bluez)"; BT_PKG=dnf; b="$(bt_action_cmds package.install bluez)"; BT_PKG=pacman; c="$(bt_action_cmds package.install bluez)"; BT_PKG=apt
t_check "L8 package.install per package manager: apt-get · dnf · pacman -S" \
    "$(r eval '[ "$a" = "S apt-get install -y bluez" ] && [ "$b" = "S dnf install -y bluez" ] && [[ "$c" == "S pacman -S "* ]]')"
a="$(bt_package audio)"; BT_AUDIO=pipewire; b="$(bt_package audio)"; BT_AUDIO=pulseaudio
t_check "L9 'audio' package follows the audio stack (pulseaudio-module-bluetooth · libspa-0.2-bluetooth)" \
    "$(r eval '[ "$a" = pulseaudio-module-bluetooth ] && [ "$b" = libspa-0.2-bluetooth ]')"
bt_action_cmds reboot.now x > /dev/null; rc=$?
t_check "L10 an unknown action → refused (rc 2): a typo in known_fixes.conf never runs something else" "$(r eval '[ $rc = 2 ]')"

bad=""; n=0
while IFS='|' read -r sym when act item; do
    [[ "$sym" =~ ^[[:space:]]*(#|$) ]] && continue
    act="$(echo $act)"; n=$((n + 1))
    for BT_PKG in apt dnf pacman; do for BT_INIT in systemd openrc; do for BT_AUDIO in pulseaudio pipewire; do
        bt_action_cmds "${act%% *}" "${act#* }" > /dev/null || bad+="$act on $BT_PKG/$BT_INIT/$BT_AUDIO; "
    done; done; done
done < "$HERE/../check/known_fixes.conf"
FAKE_OUT="$bad"
t_check "L11 every known_fixes.conf action ($n) works on all 12 environments" "$(r eval '[ -z "$bad" ] && [ $n -gt 0 ]')"

ok=0
for s in bluetooth_common.sh fake_pc.sh fake_program.sh test_bluetooth_common.sh; do bash -n "$HERE/$s" || ok=1; done
out="$(BT_NO_MIRROR_LOG=1 bash "$HERE/test_bluetooth_common.sh" --help 2>&1)"; [[ "$out" == *test_bluetooth_common.sh* ]] || ok=1
FAKE_OUT="$out"; t_check "L12 --help shows its header · bash -n OK on every lib file" $ok

t_done
