#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# fake_pc.sh — a fake PC for the app_util/bluetooth tests (sourced by the test_*.sh, never run)
#
# What for    fake_pc_new key=value …   a temp tree (sys/ etc/ run/) + bin/ of fake programs → FAKE
#                 service=enabled active=1 powered=0 adapter=0 soft=1 hard=1 init=openrc pkg=dnf|pacman
#                 audio=pipewire|none packages="bluez …" modules="…" drivers="bluetooth btusb"
#                 windows="blueman-manager pavucontrol" fail="sudo" busy=N (power on answers Busy N times)
#                 nearby="MAC|name|icon;…" paired="MAC …" connected="MAC …" connect_busy=N connect_fail=1
#                 battery="MAC=80 …" sinks="name …" cards="pactl list cards text" sendto="blueman-sendto|bluetooth-sendto|"
#             FAKE_INPUT="\n2\n"           what you would type (Enter, then 2 …)
#             fake_run script args…     runs it with PATH = the fakes + tools/ only → FAKE_RC FAKE_OUT
#             fake_calls                every fake program call, in order
#             t_start · t_check · t_done   the PASS / FAIL list every test prints
# Safe        PATH = bin/ (fakes) + tools/ (cat grep sed … only) — the real systemctl / sudo / apt-get /
#             bluetoothctl / rfkill / modprobe can never be reached, this PC is never changed
# Story       PCMAKER-21 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────

FAKE_LIB="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
FAKE_PROGRAMS="systemctl sudo dpkg-query rpm pacman apt-get dnf pactl bluetoothctl rfkill modprobe journalctl dmesg uname rc-service rc-update blueman-manager pavucontrol gnome-control-center systemsettings btmgmt hciconfig paplay speaker-test nmcli blueman-sendto bluetooth-sendto obexd xdg-open x-terminal-emulator"
FAKE_TOOLS="bash sh seq tar gzip chown kill cp mv cat grep sed awk mkdir rm tee date tr cut sort head tail basename dirname readlink ls env sleep touch wc id mktemp chmod ln find timeout setsid"
FAKE_ENV=()

fake_pc_new() {
    local service=disabled active=0 powered=1 adapter=1 soft=0 hard=0 init=systemd pkg=apt audio=pulseaudio
    local packages="bluez blueman pulseaudio-module-bluetooth" modules="module-bluetooth-discover"
    local drivers="bluetooth btusb" windows="blueman-manager pavucontrol" fail="" busy=0 nearby="" paired="" connected="" connect_busy=0 connect_fail=0 battery="" sinks="alsa_output.pci-0000_00_1f.3.analog-stereo" cards="" sendto="blueman-sendto" kv
    for kv in "$@"; do local "${kv%%=*}=${kv#*=}"; done
    FAKE="$(mktemp -d "${TMPDIR:-/tmp}/bt_fake_pc_XXXX")"
    local r="$FAKE/root" p t
    mkdir -p "$FAKE/bin" "$FAKE/tools" "$FAKE/state" "$r/etc" "$r/sys/class/rfkill/rfkill0" "$r/sys/class/bluetooth" "$r/sys/module"
    echo 'PRETTY_NAME="Fake Linux 1.0"' > "$r/etc/os-release"
    [ "$init" = "systemd" ] && mkdir -p "$r/run/systemd/system"
    [ "$adapter" = "1" ] && mkdir -p "$r/sys/class/bluetooth/hci0"
    for p in $drivers; do mkdir -p "$r/sys/module/$p"; done
    echo bluetooth > "$r/sys/class/rfkill/rfkill0/type"; echo "$soft" > "$r/sys/class/rfkill/rfkill0/soft"; echo "$hard" > "$r/sys/class/rfkill/rfkill0/hard"
    [ "$service" = "enabled" ] && echo 1 > "$FAKE/state/enabled" || echo 0 > "$FAKE/state/enabled"
    echo "$active" > "$FAKE/state/active"; echo "$powered" > "$FAKE/state/powered"; echo "$audio" > "$FAKE/state/audio"; echo "$busy" > "$FAKE/state/busy"
    tr ' ' '\n' <<< "$packages" > "$FAKE/state/packages"; tr ' ' '\n' <<< "$modules" > "$FAKE/state/modules"
    tr ' ' '\n' <<< "$fail" > "$FAKE/state/fail"; : > "$FAKE/calls.log"
    echo "$connect_busy" > "$FAKE/state/connect_busy"; echo "$connect_fail" > "$FAKE/state/connect_fail"
    echo "fake-pc" > "$FAKE/state/alias"; echo no > "$FAKE/state/discoverable"; echo yes > "$FAKE/state/pairable"
    echo "Controller AA:BB:CC:DD:EE:FF fake-pc [default]" > "$FAKE/state/controllers"
    tr ' ' '\n' <<< "$sinks" > "$FAKE/state/sinks"; echo "7	0	3	protocol-native.c	float32le 2ch 48000Hz" > "$FAKE/state/sink_inputs"
    printf '%b' "$cards" > "$FAKE/state/cards"; : > "$FAKE/state/nm"; echo "${sinks%% *}" > "$FAKE/state/default_sink"
    : > "$FAKE/state/devices"                       # MAC|name|icon|paired|trusted|connected|blocked|battery
    local dev mac pd cn
    IFS=';' read -ra devs <<< "$nearby"
    for dev in "${devs[@]}"; do
        mac="${dev%%|*}"; pd=no; cn=no
        [[ " $paired " == *" $mac "* ]] && pd=yes; [[ " $connected " == *" $mac "* ]] && cn=yes
        local bat=""; [[ " $battery " == *" $mac="* ]] && { bat="${battery#*"$mac"=}"; bat="${bat%% *}"; }
        echo "$dev|$pd|$pd|$cn|no|$bat" >> "$FAKE/state/devices"
    done

    local skip=" "
    case "$pkg" in apt) skip+="dnf pacman rpm " ;; dnf) skip+="apt-get dpkg-query pacman " ;; pacman) skip+="apt-get dpkg-query dnf rpm " ;; esac
    if [ "$init" = "systemd" ]; then skip+="rc-service rc-update "; else skip+="systemctl "; fi
    [ "$audio" = "none" ] && skip+="pactl "
    for p in blueman-manager pavucontrol gnome-control-center systemsettings; do [[ " $windows " == *" $p "* ]] || skip+="$p "; done
    for p in blueman-sendto bluetooth-sendto; do [[ " $sendto " == *" $p "* ]] || skip+="$p "; done
    for p in $FAKE_PROGRAMS; do [[ "$skip" == *" $p "* ]] || ln -s "$FAKE_LIB/fake_program.sh" "$FAKE/bin/$p"; done
    for t in $FAKE_TOOLS; do p="$(command -v "$t")" && ln -s "$p" "$FAKE/tools/$t"; done
}

fake_run() {       # script args… → FAKE_RC FAKE_OUT
    env -i PATH="$FAKE/bin:$FAKE/tools" HOME="$FAKE" LANG=C.UTF-8 BT_ROOT="$FAKE/root" FAKE_PC="$FAKE" \
        BT_FIX_LOG="$FAKE/FIX_LOG.md" BT_LOG_DIR="$FAKE/logs" BT_NO_MIRROR_LOG=1 BT_RETRY_SLEEP=0 "${FAKE_ENV[@]}" \
        "$FAKE/tools/bash" "$@" > "$FAKE/out" 2>&1 < <(printf '%b' "${FAKE_INPUT:-}")
    FAKE_RC=$?
    FAKE_OUT="$(cat "$FAKE/out")"
}

fake_calls() { cat "$FAKE/calls.log"; }
fake_called() { grep -qxF -- "$1" "$FAKE/calls.log"; }               # this exact call happened
fake_cleanup() { rm -rf "$FAKE"; FAKE_ENV=(); FAKE_INPUT=""; }

# ── the PASS / FAIL list ─────────────────────────────────────────────────────────
t_start() { T_COUNT=0; T_FAILED=(); printf '\n\033[1m%s\033[0m\n\033[36m%s\033[0m\n' "$1" "────────────────────────────────────────────────────────────"; }

t_check() {        # name  0|1 (0 = PASS)
    T_COUNT=$((T_COUNT + 1))
    if [ "$2" = 0 ]; then printf '  \033[32m✓ PASS\033[0m  %s\n' "$1"; return; fi
    printf '  \033[31m✗ FAIL\033[0m  %s\n' "$1"; T_FAILED+=("$1")
    { echo "$FAKE_OUT" | tail -n 15; echo "calls:"; [ -n "${FAKE:-}" ] && [ -f "$FAKE/calls.log" ] && cat "$FAKE/calls.log"; } | sed 's/^/        /'
}

t_done() {
    local ok=$((T_COUNT - ${#T_FAILED[@]}))
    echo
    if [ ${#T_FAILED[@]} -gt 0 ]; then
        printf '  \033[31m✗ FAIL — %s/%s · failed: %s\033[0m\n' "$ok" "$T_COUNT" "$(IFS='·'; echo "${T_FAILED[*]%% *}")"; return 1
    fi
    printf '  \033[32m✓ PASS — %s/%s\033[0m\n' "$ok" "$T_COUNT"
}

t_scripts_ok() {   # folder "label" → one check: every .sh --help shows its header · bash -n · the ones you run numbered
    local dir="$1" s out ok=0; FAKE_OUT=""
    for s in "$dir"/*.sh; do
        bash -n "$s" || { ok=1; FAKE_OUT+="bash -n: $(basename "$s")"$'\n'; }
        grep -q 'bt_start' "$s" || continue                                   # sourced files have no --help
        out="$(BT_NO_MIRROR_LOG=1 bash "$s" --help 2>&1 < /dev/null)" && [[ "$out" == *"$(basename "$s")"* ]] || { ok=1; FAKE_OUT+="$(basename "$s"): ${out:0:150}"$'\n'; }
    done
    local nums; nums="$(cd "$dir" && ls *.sh | grep -vE '^test_.*\.sh$' | grep -vE '^[0-9]{2}_' | while read -r f; do grep -q bt_start "$f" && echo "$f"; done)"
    [ -z "$nums" ] || { ok=1; FAKE_OUT+="unnumbered: $nums"; }
    t_check "$2 every script: --help · bash -n · the ones you run are numbered" $ok
}
