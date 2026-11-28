#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# fake_program.sh — every fake program of the fake PC (lib/fake_pc.sh links it as systemctl, sudo, …)
#
# What for    acts as the program it is called as, reading + changing the fake state in $FAKE_PC/state/,
#             and writes every call into $FAKE_PC/calls.log — never run it by hand
# Story       PCMAKER-21 · grown with every story of epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────
name="$(basename "$0")"; S="$FAKE_PC/state"; R="$BT_ROOT"
echo "$name $*" >> "$FAKE_PC/calls.log"
grep -qxF "$name" "$S/fail" && { echo "$name: fake failure"; exit 1; }
has() { grep -qxF "$1" "$S/$2"; }
put() { echo "$2" > "$S/$1"; }
get() { cat "$S/$1"; }
D="$S/devices"                                   # MAC|name|icon|paired|trusted|connected|blocked|battery
field() { grep -F "$1|" "$D" | head -n 1 | cut -d'|' -f"$2"; }
setf() { awk -F'|' -v OFS='|' -v m="$1" -v f="$2" -v v="$3" '$1 == m { $f = v } 1' "$D" > "$D.new"; cat "$D.new" > "$D"; rm "$D.new"; }
pkg_add() { echo "$1" >> "$S/packages"; }
pkg_del() { grep -vxF "$1" "$S/packages" > "$S/p.new"; cat "$S/p.new" > "$S/packages"; rm "$S/p.new"; }

case "$name" in
    sudo) exec "$@" ;;
    systemctl)
        [ "${1:-}" = "--user" ] && exit 0
        case "$1" in
            is-enabled) [ "$(get enabled)" = 1 ] && { echo enabled; exit 0; }; echo disabled; exit 1 ;;
            is-active)  [ "$(get active)" = 1 ] && { echo active; exit 0; }; echo inactive; exit 3 ;;
            enable)     put enabled 1; [ "$2" = "--now" ] && put active 1; echo "Created symlink … bluetooth.service" ;;
            disable)    put enabled 0; echo "Removed … bluetooth.service" ;;
            start|restart) put active 1 ;;
            stop)       put active 0 ;;
        esac ;;
    rc-update)  case "$1" in show) [ "$(get enabled)" = 1 ] && echo "bluetooth | default" ;; add) put enabled 1 ;; del) put enabled 0 ;; esac ;;
    rc-service) case "$2" in status) [ "$(get active)" = 1 ] || exit 3 ;; start|restart) put active 1 ;; stop) put active 0 ;; esac ;;
    dpkg-query)
        pkg="${*: -1}"
        has "$pkg" packages || { echo "dpkg-query: no packages found matching $pkg"; exit 1; }
        [[ "$*" == *Status* ]] && echo "install ok installed" || echo "1.0-fake" ;;
    apt-get|dnf)
        case "$1" in
            install|reinstall) has "${*: -1}" packages || pkg_add "${*: -1}"; echo "Setting up ${*: -1} (fake) …" ;;
            remove|purge)      pkg_del "${*: -1}"; echo "Removing ${*: -1} (fake) …" ;;
            update|makecache)  echo "Reading package lists… (fake)" ;;
        esac ;;
    pacman)
        case "$1" in
            -S)        has "${*: -1}" packages || pkg_add "${*: -1}"; echo "installing ${*: -1} (fake)" ;;
            -Sy)       echo "synchronizing (fake)" ;;
            -R|-Rns)   pkg_del "${*: -1}"; echo "removing ${*: -1} (fake)" ;;
            *)         has "${*: -1}" packages && echo "${*: -1} 1.0-fake" || { echo "error: package '${*: -1}' was not found"; exit 1; } ;;
        esac ;;
    rpm) has "${*: -1}" packages && echo "${*: -1}-1.0-fake" || { echo "package ${*: -1} is not installed"; exit 1; } ;;
    pactl)
        case "$1" in
            info) [ "$(get audio)" = pipewire ] && echo "Server Name: PulseAudio (on PipeWire 1.0.5)" || echo "Server Name: pulseaudio" ;;
            list)
                case "$2 ${3:-}" in
                    "modules short") n=0; while read -r m; do [ -n "$m" ] && echo "$n	$m	"; n=$((n + 1)); done < "$S/modules" ;;
                    "short sinks")   n=0; while read -r m; do [ -n "$m" ] && echo "$n	$m	module-x.c	s16le 2ch 44100Hz	RUNNING"; n=$((n + 1)); done < "$S/sinks" ;;
                    "short sink-inputs") cat "$S/sink_inputs" ;;
                    "cards "*)       cat "$S/cards" ;;
                esac ;;
            load-module) echo "$2" >> "$S/modules"; echo 42 ;;
            set-default-sink) put default_sink "$2" ;;
            move-sink-input) : ;;
            set-card-profile)
                grep -q "^		$3: " "$S/cards" || { echo "Failure: No such entity"; exit 1; }
                awk -v c="$2" -v p="$3" '/^\tName: /{cur=substr($0,8)} /^\tActive Profile: / && cur==c {$0="\tActive Profile: " p} {print}' "$S/cards" > "$S/cards.new"
                cat "$S/cards.new" > "$S/cards"; rm "$S/cards.new" ;;
            get-default-sink) cat "$S/default_sink" ;;
        esac ;;
    bluetoothctl)
        while [ "${1:-}" = "--agent" ] || [ "${1:-}" = "--timeout" ]; do shift 2; done
        case "${1:-}" in
            --version) echo "bluetoothctl: 5.72" ;;
            list) cat "$S/controllers" ;;
            show)
                echo "Controller AA:BB:CC:DD:EE:FF (public)"
                echo "	Alias: $(get alias)"
                [ "$(get powered)" = 1 ] && echo "	Powered: yes" || echo "	Powered: no"
                echo "	Discoverable: $(get discoverable)"; echo "	Pairable: $(get pairable)" ;;
            power)
                if [ "$2" = "off" ]; then put powered 0; echo "Changing power off succeeded"; exit 0; fi
                b="$(get busy)"
                if [ "$b" -gt 0 ]; then put busy $((b - 1)); echo "Failed to set power on: org.bluez.Error.Busy"; exit 1; fi
                put powered 1; echo "Changing power on succeeded" ;;
            discoverable) put discoverable "$( [ "$2" = on ] && echo yes || echo no)"; echo "Changing discoverable $2 succeeded" ;;
            pairable)     put pairable "$( [ "$2" = on ] && echo yes || echo no)"; echo "Changing pairable $2 succeeded" ;;
            system-alias) put alias "$2"; echo "Changing $2 succeeded" ;;
            scan) while IFS='|' read -r m n _; do echo "[NEW] Device $m $n"; done < "$D" ;;
            devices) while IFS='|' read -r m n _; do echo "Device $m $n"; done < "$D" ;;
            info)
                [ -n "$(field "$2" 1)" ] || { echo "Device $2 not available"; exit 1; }
                printf 'Device %s (public)\n\tName: %s\n\tIcon: %s\n\tPaired: %s\n\tTrusted: %s\n\tBlocked: %s\n\tConnected: %s\n' \
                    "$2" "$(field "$2" 2)" "$(field "$2" 3)" "$(field "$2" 4)" "$(field "$2" 5)" "$(field "$2" 7)" "$(field "$2" 6)"
                bat="$(field "$2" 8)"; [ -n "$bat" ] && printf '\tBattery Percentage: 0x%02x (%s)\n' "$bat" "$bat"
                exit 0 ;;
            pair)  setf "$2" 4 yes; echo "Pairing successful" ;;
            trust) setf "$2" 5 yes; echo "Changing $2 trust succeeded" ;;
            untrust) setf "$2" 5 no; echo "Changing $2 untrust succeeded" ;;
            block)   setf "$2" 7 yes; setf "$2" 6 no; echo "Changing $2 block succeeded" ;;
            unblock) setf "$2" 7 no; echo "Changing $2 unblock succeeded" ;;
            disconnect) setf "$2" 6 no; echo "Successful disconnected" ;;
            remove) grep -vF "$2|" "$D" > "$D.new"; cat "$D.new" > "$D"; rm "$D.new"; echo "Device has been removed" ;;
            connect)
                b="$(get connect_busy)"
                if [ "$b" -gt 0 ]; then put connect_busy $((b - 1)); echo "Failed to connect: org.bluez.Error.Busy"; exit 1; fi
                [ "$(get connect_fail)" = 1 ] && { echo "Failed to connect: org.bluez.Error.Failed br-connection-page-timeout"; exit 1; }
                setf "$2" 6 yes; echo "Connection successful" ;;
        esac ;;
    rfkill)   [ "$1" = block ] && echo 1 > "$R/sys/class/rfkill/rfkill0/soft" || echo 0 > "$R/sys/class/rfkill/rfkill0/soft" ;;
    modprobe) if [ "$1" = "-r" ]; then rmdir "$R/sys/module/$2"; else mkdir -p "$R/sys/module/${*: -1}"; fi ;;
    journalctl|dmesg) echo "fake: Bluetooth: hci0: firmware loaded"; echo "fake: something else" ;;
    uname) echo "6.8.0-fake" ;;
    obexd) [[ "$*" == *--nodetach* ]] && exec sleep 20 ;;
    hciconfig) [ "${2:-}" = reset ] || printf '%s:\tType: Primary  Bus: USB\n\tBD Address: 00:11:22:33:44:5%s  ACL MTU: 1021:4\n' "$1" "${1#hci}" ;;
    nmcli)
        touch "$S/nm" "$S/nm.active"
        case "$*" in
            "-t -f NAME connection show --active") cat "$S/nm.active" ;;
            "-t -f NAME connection show")          cat "$S/nm" ;;
            "connection add "*) n="$(sed -n 's/.*con-name \([^ ]*\).*/\1/p' <<< "$*")"; echo "$n" >> "$S/nm"; echo "Connection '$n' successfully added." ;;
            "connection up "*)   grep -qxF "$3" "$S/nm" || { echo "Error: unknown connection '$3'."; exit 10; }
                                 [ -f "$S/nm_fail" ] && [ "$(get nm_fail)" = 1 ] && { echo "Error: Connection activation failed: bluetooth tethering off?"; exit 4; }
                                 echo "$3" >> "$S/nm.active"; echo "Connection successfully activated" ;;
            "connection down "*) grep -vxF "$3" "$S/nm.active" > "$S/nm.x"; cat "$S/nm.x" > "$S/nm.active"; echo "Connection '$3' successfully deactivated." ;;
        esac ;;
esac
exit 0
