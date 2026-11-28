#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# bluetooth_common.sh — what every app_util/bluetooth/<folder>/*.sh shares (sourced, never run)
#
# What for    bt_start        --help from the script's header · mirror log
#             bt_environment  package manager · init · audio · desktop · OS → BT_PKG BT_INIT BT_AUDIO …
#                             unknown → ⚠ WARN + default, never stop
#             bt_run          a program, output kept in BT_OUT, exit code in BT_RC (the caller shows it)
#             bt_run_live     a program shown line by line as it runs (--sudo: password asked inside the run)
#             bt_do_action    one fix action of known_fixes.conf → the right command for THIS PC
#             bt_title · bt_row · bt_say   the colours every script prints with
# How         source "$(dirname "$0")/../lib/bluetooth_common.sh"; bt_start "$@"
# Safe        every path is read under BT_ROOT (default /) and every program found on PATH —
#             the tests use a temp tree + fake programs, the real systemctl / sudo are never called
# Story       PCMAKER-21 · epic PCMAKER-20 · bash only (owner rule: pc-maker = .sh, no Python)
# ─────────────────────────────────────────────────────────────────────────────

BT_LIB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BT_DIR="$(dirname "$BT_LIB_DIR")"                          # app_util/bluetooth/
PCMAKER="$(dirname "$(dirname "$BT_DIR")")"                 # pc-maker/
BT_ROOT="${BT_ROOT:-/}"; BT_ROOT="${BT_ROOT%/}"
BT_LOG_DIR="${BT_LOG_DIR:-$PCMAKER/logs}"                   # git-ignored; tests use a temp dir

BOLD=$'\033[1m'; DIM=$'\033[2m'; RED=$'\033[31m'; GREEN=$'\033[32m'; YELLOW=$'\033[33m'; CYAN=$'\033[36m'; OFF=$'\033[0m'

# ── start: --help + mirror log ───────────────────────────────────────────────────
bt_help() {        # the header of the script that was run, labels in bold
    awk -v B="$BOLD" -v O="$OFF" 'NR == 1 { next } !/^#/ { exit } /^# ─/ { next }
        { sub(/^# ?/, "")
          if (match($0, /^[A-Z][A-Za-z ]*[a-z]  +/)) { l = substr($0, 1, RLENGTH); sub(/ +$/, "", l)
              print B l O substr($0, length(l) + 1) } else print }' "$1"
}

bt_start() {
    local door; door="$(cd "$(dirname "$0")" && pwd)/$(basename "$0")"
    local a
    for a in "$@"; do
        case "$a" in -h|--help) bt_help "$door"; exit 0 ;; esac
    done
    [ "${BT_NO_MIRROR_LOG:-}" = "1" ] && return 0
    local d="$BT_DIR"
    while [ ! -d "$d/mountspace" ] && [ "$d" != "/" ]; do d="$(dirname "$d")"; done
    if [ -f "$d/ccc/scripts/lib/create_logging_path.sh" ]; then      # inside the owner's workspace
        source "$d/ccc/scripts/lib/create_logging_path.sh"
        LOG_FILE="$(get_mirror_log_path "$door")"
    else                                                            # any other PC: pc-maker/logs/
        LOG_FILE="$BT_LOG_DIR/${door#"$PCMAKER"/}"; LOG_FILE="${LOG_FILE%.sh}_sh.log"
    fi
    mkdir -p "$(dirname "$LOG_FILE")" && touch "$LOG_FILE" || { bt_say warn "⚠ no log: cannot write $LOG_FILE"; return 0; }
    exec > >(awk '{ print strftime("[%Y-%m-%d %H:%M:%S]"), $0; fflush() }' | tee -a "$LOG_FILE") 2>&1
    export LOG_FILE
    echo "[logging] → $LOG_FILE"
}

# ── print ────────────────────────────────────────────────────────────────────────
bt_title() { printf '\n%s%s%s\n%s%s%s\n' "$BOLD" "$1" "$OFF" "$CYAN" "────────────────────────────────────────────────────────────" "$OFF"; }

bt_row() {         # name  pass|fail|skip  text
    local mark
    case "$2" in pass) mark="${GREEN}✓ PASS${OFF}" ;; fail) mark="${RED}✗ FAIL${OFF}" ;; *) mark="${YELLOW}– SKIP${OFF}" ;; esac
    printf '  %s%-16s%s %s  %s\n' "$BOLD" "$1" "$OFF" "$mark" "$3"
}

bt_say() {         # ok|warn|fail|info  text
    local c=""
    case "$1" in ok) c="$GREEN" ;; warn) c="$YELLOW" ;; fail) c="$RED" ;; info) c="$CYAN" ;; esac
    printf '  %s%s%s\n' "$c" "$2" "$OFF"
}

# ── run programs (output never swallowed: kept in BT_OUT or shown) ───────────────
bt_have() { command -v "$1" >/dev/null; }       # only "is it there?" — no program output is thrown away

bt_run() {
    if ! bt_have "$1"; then BT_RC=127; BT_OUT="not found: $1"; return 127; fi
    if bt_have timeout; then BT_OUT="$(timeout 20 "$@" 2>&1 </dev/null)"; else BT_OUT="$("$@" 2>&1 </dev/null)"; fi
    BT_RC=$?
    return $BT_RC
}

bt_run_live() {    # [--sudo] program args…  → its exit code · its output also kept in BT_LIVE_OUT
    local cmd=() rc tmp
    if [ "$1" = "--sudo" ]; then shift; [ "$(id -u)" != "0" ] && cmd=(sudo); fi
    cmd+=("$@")
    BT_LIVE_OUT=""
    if ! bt_have "${cmd[0]}"; then bt_say fail "not found: ${cmd[0]}"; return 127; fi
    printf '  %s$ %s%s\n' "$DIM" "${cmd[*]}" "$OFF"
    tmp="$(mktemp)"
    "${cmd[@]}" 2>&1 | tee "$tmp" | sed 's/^/    /'
    rc="${PIPESTATUS[0]}"
    BT_LIVE_OUT="$(cat "$tmp")"; rm -f "$tmp"
    return "$rc"
}

# a just-started adapter answers "org.bluez.Error.Busy" for a moment (real case 2026-11-28, PCMAKER-21):
# wait + try again instead of calling it failed · BT_RETRY_SLEEP / BT_RETRY_TRIES (the tests use 0 s)
BT_RETRY_SLEEP="${BT_RETRY_SLEEP:-1}"
BT_RETRY_TRIES="${BT_RETRY_TRIES:-5}"

bt_run_live_retry() {  # like bt_run_live, but "Busy" → wait BT_RETRY_SLEEP s, up to BT_RETRY_TRIES tries
    local n rc
    for n in $(seq 1 "$BT_RETRY_TRIES"); do
        bt_run_live "$@"; rc=$?
        [ "$rc" = 0 ] && return 0
        [[ "$BT_LIVE_OUT" == *Busy* ]] || return "$rc"
        [ "$n" -lt "$BT_RETRY_TRIES" ] && { bt_say info "adapter busy (still starting) — try $((n + 1))/$BT_RETRY_TRIES in ${BT_RETRY_SLEEP}s"; sleep "$BT_RETRY_SLEEP"; }
    done
    return "$rc"
}

bt_wait_adapter() {    # after the service starts: wait (≤ BT_RETRY_TRIES × BT_RETRY_SLEEP s) until the adapter answers + is powered
    local n
    for n in $(seq 1 "$BT_RETRY_TRIES"); do
        bt_run bluetoothctl show
        [[ "$BT_OUT" == *"Powered: yes"* ]] && return 0
        sleep "$BT_RETRY_SLEEP"
    done
    return 1
}

# ── environment ──────────────────────────────────────────────────────────────────
bt_environment() {
    BT_OS="unknown Linux"
    if [ -f "$BT_ROOT/etc/os-release" ]; then
        BT_OS="$(sed -n 's/^PRETTY_NAME="\{0,1\}\([^"]*\)"\{0,1\}$/\1/p' "$BT_ROOT/etc/os-release")"
        BT_OS="${BT_OS:-unknown Linux}"
    fi
    BT_DESKTOP="${XDG_CURRENT_DESKTOP:-unknown}"
    BT_PKG=""
    local p
    for p in apt-get:apt dnf:dnf pacman:pacman; do
        bt_have "${p%%:*}" && { BT_PKG="${p#*:}"; break; }
    done
    BT_INIT=""
    if [ -d "$BT_ROOT/run/systemd/system" ] && bt_have systemctl; then BT_INIT=systemd
    elif bt_have rc-service; then BT_INIT=openrc; fi
    BT_AUDIO=""
    if bt_run pactl info; then
        case "${BT_OUT,,}" in *pipewire*) BT_AUDIO=pipewire ;; *) BT_AUDIO=pulseaudio ;; esac
    fi
    [ -z "$BT_PKG" ]   && { BT_PKG=apt;          [ "${1:-}" = "--quiet" ] || bt_say warn "⚠ pkg not found on this PC — using the default: apt"; }
    [ -z "$BT_INIT" ]  && { BT_INIT=systemd;     [ "${1:-}" = "--quiet" ] || bt_say warn "⚠ init not found on this PC — using the default: systemd"; }
    [ -z "$BT_AUDIO" ] && { BT_AUDIO=pulseaudio; [ "${1:-}" = "--quiet" ] || bt_say warn "⚠ audio not found on this PC — using the default: pulseaudio"; }
    return 0
}

bt_env_line() { echo "$BT_OS · $BT_PKG · $BT_INIT · $BT_AUDIO · $BT_DESKTOP"; }

bt_env_get() {     # pkg | init | audio | os | desktop → its value
    case "$1" in pkg) echo "$BT_PKG" ;; init) echo "$BT_INIT" ;; audio) echo "$BT_AUDIO" ;; os) echo "$BT_OS" ;; desktop) echo "$BT_DESKTOP" ;; esac
}

bt_package() {     # bluez | blueman | audio → the package name on this PC
    local key="$1"; [ "$1" = "audio" ] && key="audio_$BT_AUDIO"
    case "$BT_PKG:$key" in
        *:bluez)                 echo bluez ;;
        *:blueman)               echo blueman ;;
        apt:audio_pulseaudio|dnf:audio_pulseaudio) echo pulseaudio-module-bluetooth ;;
        apt:audio_pipewire)      echo libspa-0.2-bluetooth ;;
        dnf:audio_pipewire)      echo pipewire-pulseaudio ;;
        pacman:audio_pulseaudio) echo pulseaudio-bluetooth ;;
        pacman:audio_pipewire)   echo pipewire-pulse ;;
        *)                       echo "$1" ;;
    esac
}

bt_package_installed() {
    case "$BT_PKG" in
        apt)    bt_run dpkg-query -W -f='${Status}' "$1"; [ "$BT_RC" = 0 ] && [[ "$BT_OUT" == *"install ok installed"* ]] ;;
        dnf)    bt_run rpm -q "$1" ;;
        pacman) bt_run pacman -Q "$1" ;;
    esac
}

bt_package_version() {
    case "$BT_PKG" in
        apt)    bt_run dpkg-query -W -f='${Version}' "$1" ;;
        dnf)    bt_run rpm -q "$1" ;;
        pacman) bt_run pacman -Q "$1" ;;
    esac
    [ "$BT_RC" = 0 ] && [ -n "$BT_OUT" ] && echo "$BT_OUT" || echo "not installed"
}

# ── fix actions (known_fixes.conf names these → the command for THIS PC) ─────────
bt_pkg_cmd() {     # install | remove | purge | reinstall | refresh → the package command of this PC
    case "$BT_PKG:$1" in
        dnf:install)       echo "dnf install -y" ;;          pacman:install)   echo "pacman -S --noconfirm --needed" ;;
        dnf:remove)        echo "dnf remove -y" ;;           pacman:remove)    echo "pacman -R --noconfirm" ;;
        dnf:purge)         echo "dnf remove -y" ;;           pacman:purge)     echo "pacman -Rns --noconfirm" ;;
        dnf:reinstall)     echo "dnf reinstall -y" ;;        pacman:reinstall) echo "pacman -S --noconfirm" ;;
        dnf:refresh)       echo "dnf makecache" ;;           pacman:refresh)   echo "pacman -Sy" ;;
        *:remove)          echo "apt-get remove -y" ;;       *:purge)          echo "apt-get purge -y" ;;
        *:reinstall)       echo "apt-get install --reinstall -y" ;;
        *:refresh)         echo "apt-get update" ;;          *)                echo "apt-get install -y" ;;
    esac
}
bt_install_cmd() { bt_pkg_cmd install; }

bt_service_cmd() { # start | stop | restart | boot_on | boot_off  service → the command for this init
    if [ "$BT_INIT" = "openrc" ]; then
        case "$1" in boot_on) echo "rc-update add $2 default" ;; boot_off) echo "rc-update del $2 default" ;; *) echo "rc-service $2 $1" ;; esac
    else
        case "$1" in boot_on) echo "systemctl enable $2" ;; boot_off) echo "systemctl disable $2" ;; *) echo "systemctl $1 $2" ;; esac
    fi
}

bt_action_cmds() { # action arg → one line per command: "S cmd…" (needs sudo) · "- cmd…" · none for advice · rc 2 unknown
    case "$1" in
        service.enable)
            if [ "$BT_INIT" = "openrc" ]; then echo "S rc-update add $2 default"; echo "S rc-service $2 start"
            else echo "S systemctl enable --now $2"; fi ;;
        service.start|service.stop|service.restart|service.boot_on|service.boot_off)
                           echo "S $(bt_service_cmd "${1#service.}" "$2")" ;;
        rfkill.unblock)    echo "S rfkill unblock $2" ;;
        rfkill.block)      echo "S rfkill block $2" ;;
        module.load)       echo "S modprobe $2" ;;
        module.unload)     echo "S modprobe -r $2" ;;
        package.install|package.remove|package.purge|package.reinstall)
                           echo "S $(bt_pkg_cmd "${1#package.}") $(bt_package "$2")" ;;
        package.refresh)   echo "S $(bt_pkg_cmd refresh)" ;;
        adapter.power_on)  echo "- bluetoothctl power on" ;;
        adapter.power_off) echo "- bluetoothctl power off" ;;
        audio.load_module) echo "- pactl load-module $2" ;;
        advice)            ;;
        *)                 return 2 ;;
    esac
}

bt_do_action() {   # action arg → 0 when every command exited 0 (advice → 1: nothing was done)
    local cmds line rc=0
    if ! cmds="$(bt_action_cmds "$1" "$2")"; then bt_say fail "unknown fix action: $1"; return 1; fi
    if [ -z "$cmds" ]; then bt_say warn "→ $2"; return 1; fi
    [[ "$cmds" == S* || "$cmds" == *$'\nS'* ]] && [ "$(id -u)" != "0" ] && bt_say info "needs your password (sudo) — asked now:"
    while read -r line <&3; do               # fd 3: sudo / apt-get never eat these lines
        # shellcheck disable=SC2086   # the command words are split on purpose
        if [ "${line%% *}" = "S" ]; then bt_run_live --sudo ${line#* } || rc=1
        else bt_run_live_retry ${line#* } || rc=1; fi
    done 3<<< "$cmds"
    # the service just started → give the adapter its moment before anything checks it again
    [[ "$1" == service.enable || "$1" == service.start || "$1" == service.restart ]] && [ $rc = 0 ] && { bt_wait_adapter || bt_say info "adapter not powered yet — the next fix powers it on"; }
    return $rc
}
