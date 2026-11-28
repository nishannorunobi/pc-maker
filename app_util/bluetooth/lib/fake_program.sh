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
        while [ "${1:-}" = "--agent" ] || [ "${1:-}" = "--timeout" ]; do shift 2; done
        D="$S/devices"
        field() { grep -F "$1|" "$D" | head -n 1 | cut -d'|' -f"$2"; }
        setf() { awk -F'|' -v OFS='|' -v m="$1" -v f="$2" -v v="$3" '$1 == m { $f = v } 1' "$D" > "$D.new"; cat "$D.new" > "$D"; rm "$D.new"; }
        case "${1:-}" in
            --version) echo "bluetoothctl: 5.72" ;;
            show) echo "Controller AA:BB:CC:DD:EE:FF"; [ "$(cat "$S/powered")" = 1 ] && echo "	Powered: yes" || echo "	Powered: no" ;;
            power)
                b="$(cat "$S/busy")"
                if [ "$b" -gt 0 ]; then echo $((b - 1)) > "$S/busy"; echo "Failed to set power on: org.bluez.Error.Busy"; exit 1; fi
                echo 1 > "$S/powered"; echo "Changing power on succeeded" ;;
            scan) while IFS='|' read -r m n _; do echo "[NEW] Device $m $n"; done < "$D" ;;
            devices) while IFS='|' read -r m n _; do echo "Device $m $n"; done < "$D" ;;
            info)
                [ -n "$(field "$2" 1)" ] || { echo "Device $2 not available"; exit 1; }
                printf 'Device %s (public)\n\tName: %s\n\tIcon: %s\n\tPaired: %s\n\tTrusted: %s\n\tConnected: %s\n' \
                    "$2" "$(field "$2" 2)" "$(field "$2" 3)" "$(field "$2" 4)" "$(field "$2" 5)" "$(field "$2" 6)" ;;
            pair)  setf "$2" 4 yes; echo "Pairing successful" ;;
            trust) setf "$2" 5 yes; echo "Changing $2 trust succeeded" ;;
            connect)
                b="$(cat "$S/connect_busy")"
                if [ "$b" -gt 0 ]; then echo $((b - 1)) > "$S/connect_busy"; echo "Failed to connect: org.bluez.Error.Busy"; exit 1; fi
                [ "$(cat "$S/connect_fail")" = 1 ] && { echo "Failed to connect: org.bluez.Error.Failed br-connection-page-timeout"; exit 1; }
                setf "$2" 6 yes; echo "Connection successful" ;;
        esac ;;
    rfkill)   echo 0 > "$R/sys/class/rfkill/rfkill0/soft" ;;
    modprobe) mkdir -p "$R/sys/module/${*: -1}" ;;
    journalctl|dmesg) echo "fake: Bluetooth: hci0: firmware loaded"; echo "fake: something else" ;;
    uname) echo "6.8.0-fake" ;;
esac
exit 0
