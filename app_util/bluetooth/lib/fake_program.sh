#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# fake_program.sh — every fake program of the fake PC (lib/fake_pc.sh links it as systemctl, sudo, …)
#
# What for    acts as the program it is called as, reading + changing the fake state in $FAKE_PC/state/,
#             and writes every call into $FAKE_PC/calls.log — never run it by hand
# Story       PCMAKER-21 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────
name="$(basename "$0")"; S="$FAKE_PC/state"; R="$BT_ROOT"
echo "$name $*" >> "$FAKE_PC/calls.log"
grep -qxF "$name" "$S/fail" && { echo "$name: fake failure"; exit 1; }
has() { grep -qxF "$1" "$S/$2"; }
case "$name" in
    sudo) exec "$@" ;;
    systemctl)
        case "$1" in
            is-enabled) [ "$(cat "$S/enabled")" = 1 ] && { echo enabled; exit 0; }; echo disabled; exit 1 ;;
            is-active)  [ "$(cat "$S/active")" = 1 ] && { echo active; exit 0; }; echo inactive; exit 3 ;;
            enable)     echo 1 > "$S/enabled"; echo 1 > "$S/active"; echo "Created symlink … bluetooth.service" ;;
        esac ;;
    rc-update)  case "$1" in show) [ "$(cat "$S/enabled")" = 1 ] && echo "bluetooth | default" ;; add) echo 1 > "$S/enabled" ;; esac ;;
    rc-service) case "$2" in status) [ "$(cat "$S/active")" = 1 ] || exit 3 ;; start) echo 1 > "$S/active" ;; esac ;;
    dpkg-query)
        pkg="${*: -1}"
        has "$pkg" packages || { echo "dpkg-query: no packages found matching $pkg"; exit 1; }
        [[ "$*" == *Status* ]] && echo "install ok installed" || echo "1.0-fake" ;;
    apt-get|dnf) echo "${*: -1}" >> "$S/packages"; echo "Setting up ${*: -1} (fake) …" ;;
    pacman)
        if [ "$1" = "-S" ]; then echo "${*: -1}" >> "$S/packages"; echo "installing ${*: -1} (fake)"
        elif has "${*: -1}" packages; then echo "${*: -1} 1.0-fake"
        else echo "error: package '${*: -1}' was not found"; exit 1; fi ;;
    rpm) has "${*: -1}" packages && echo "${*: -1}-1.0-fake" || { echo "package ${*: -1} is not installed"; exit 1; } ;;
    pactl)
        case "$1" in
            info) [ "$(cat "$S/audio")" = pipewire ] && echo "Server Name: PulseAudio (on PipeWire 1.0.5)" || echo "Server Name: pulseaudio" ;;
            list) n=0; while read -r m; do [ -n "$m" ] && echo "$n	$m	"; n=$((n + 1)); done < "$S/modules" ;;
            load-module) echo "$2" >> "$S/modules"; echo 42 ;;
        esac ;;
    bluetoothctl)
        case "$1" in
            --version) echo "bluetoothctl: 5.72" ;;
            show) echo "Controller AA:BB:CC:DD:EE:FF"; [ "$(cat "$S/powered")" = 1 ] && echo "	Powered: yes" || echo "	Powered: no" ;;
            power)
                b="$(cat "$S/busy")"
                if [ "$b" -gt 0 ]; then echo $((b - 1)) > "$S/busy"; echo "Failed to set power on: org.bluez.Error.Busy"; exit 1; fi
                echo 1 > "$S/powered"; echo "Changing power on succeeded" ;;
        esac ;;
    rfkill)   echo 0 > "$R/sys/class/rfkill/rfkill0/soft" ;;
    modprobe) mkdir -p "$R/sys/module/${*: -1}" ;;
    journalctl|dmesg) echo "fake: Bluetooth: hci0: firmware loaded"; echo "fake: something else" ;;
    uname) echo "6.8.0-fake" ;;
esac
exit 0
