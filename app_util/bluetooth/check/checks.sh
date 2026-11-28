#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# checks.sh — the Bluetooth checks + the known-fix lookup (sourced by the check/ scripts, never run)
#
# What for    bt_check_all   every check → ROW_NAME[] ROW_OK[] (pass|fail|skip) ROW_TEXT[] ROW_SYM[]
#             bt_show        the table + one PASS / FAIL line → 0 = all PASS
#             bt_find_fix    symptom → the first matching known_fixes.conf line → FIX_ACTION FIX_ARG FIX_ITEM
#             bt_log_fix     one row into app_util/bluetooth/FIX_LOG.md
# Needs       lib/bluetooth_common.sh sourced + bt_environment run first
# Story       PCMAKER-21 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────

BT_CHECK_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BT_KNOWN_FIXES="${BT_KNOWN_FIXES:-$BT_CHECK_DIR/known_fixes.conf}"
BT_FIX_LOG="${BT_FIX_LOG:-$BT_DIR/FIX_LOG.md}"
BT_FIX_DOOR="bash app_util/bluetooth/check/02_fix_bluetooth.sh"

_bt_add() { ROW_NAME+=("$1"); ROW_OK+=("$2"); ROW_TEXT+=("$3"); ROW_SYM+=("$4"); }

bt_check_all() {
    ROW_NAME=(); ROW_OK=(); ROW_TEXT=(); ROW_SYM=()
    local d adapters="" ok

    # 1 adapter
    for d in "$BT_ROOT"/sys/class/bluetooth/hci*; do [ -e "$d" ] && adapters+="${adapters:+, }$(basename "$d")"; done
    if [ -n "$adapters" ]; then _bt_add adapter pass "$adapters" no_adapter
    else _bt_add adapter fail "no Bluetooth adapter found" no_adapter; fi

    # 2 driver
    local mods=""
    for d in bluetooth btusb; do [ -d "$BT_ROOT/sys/module/$d" ] && mods+="${mods:+ · }$d"; done
    if [ "$mods" = "bluetooth · btusb" ]; then _bt_add driver pass "$mods loaded" driver_missing
    else _bt_add driver fail "${mods:-none} loaded (need bluetooth · btusb)" driver_missing; fi

    # 3 radio (rfkill)
    local soft="" hard=""
    for d in "$BT_ROOT"/sys/class/rfkill/rfkill*; do
        [ -f "$d/type" ] && [ "$(cat "$d/type")" = "bluetooth" ] || continue
        soft="$(cat "$d/soft")"; hard="$(cat "$d/hard")"
    done
    if [ "$hard" = "1" ]; then   _bt_add radio fail "blocked by a switch / Fn key / BIOS" rfkill_hard
    elif [ "$soft" = "1" ]; then _bt_add radio fail "blocked (soft)" rfkill_soft
    elif [ -z "$soft" ]; then    _bt_add radio skip "no rfkill entry" rfkill_soft
    else                         _bt_add radio pass "not blocked" rfkill_soft; fi

    # 4 package
    local pkg; pkg="$(bt_package bluez)"
    if bt_package_installed "$pkg"; then _bt_add package pass "$pkg installed" package_missing
    else _bt_add package fail "$pkg not installed" package_missing; fi

    # 5 + 6 service
    local enabled=no active=no
    if [ "$BT_INIT" = "openrc" ]; then
        bt_run rc-update show default; [[ "$BT_OUT" == *bluetooth* ]] && enabled=yes
        bt_run rc-service bluetooth status && active=yes
    else
        bt_run systemctl is-enabled bluetooth; [ "$BT_OUT" = "enabled" ] && enabled=yes
        bt_run systemctl is-active bluetooth;  [ "$BT_OUT" = "active" ] && active=yes
    fi
    if [ $enabled = yes ]; then _bt_add "start at boot" pass enabled service_disabled
    else _bt_add "start at boot" fail disabled service_disabled; fi
    if [ $active = yes ]; then _bt_add service pass running service_inactive
    else _bt_add service fail "not running" service_inactive; fi

    # 7 adapter power (needs the service)
    if [ $active = yes ]; then
        bt_run bluetoothctl show
        if [[ "$BT_OUT" == *"Powered: yes"* ]]; then _bt_add "adapter power" pass on adapter_off
        elif [ "$BT_RC" = 0 ]; then _bt_add "adapter power" fail off adapter_off
        else _bt_add "adapter power" fail "$BT_OUT" adapter_off; fi
    else
        _bt_add "adapter power" skip "needs the service running first" adapter_off
    fi

    # 8 audio
    local apkg; apkg="$(bt_package audio)"
    if ! bt_package_installed "$apkg"; then
        _bt_add audio fail "$apkg not installed" audio_package_missing
    elif [ "$BT_AUDIO" = "pulseaudio" ]; then
        bt_run pactl list modules short
        if [[ "$BT_OUT" == *module-bluetooth-discover* ]]; then _bt_add audio pass "PulseAudio bluetooth module loaded" audio_module_not_loaded
        else _bt_add audio fail "PulseAudio bluetooth module not loaded" audio_module_not_loaded; fi
    else
        _bt_add audio pass "PipeWire bluetooth ($apkg) installed" audio_package_missing
    fi
}

bt_show() {
    bt_title "Bluetooth on this PC"
    printf '  %s%s%s\n' "$DIM" "$(bt_env_line)" "$OFF"
    local i failed=0
    for i in "${!ROW_NAME[@]}"; do
        bt_row "${ROW_NAME[$i]}" "${ROW_OK[$i]}" "${ROW_TEXT[$i]}"
        [ "${ROW_OK[$i]}" = "fail" ] && failed=$((failed + 1))
    done
    echo
    if [ $failed -gt 0 ]; then
        bt_say fail "✗ FAIL — $failed problem(s) · run: $BT_FIX_DOOR"; return 1
    fi
    bt_say ok "✓ PASS — Bluetooth is ready · pair: bash app_util/bluetooth/devices/01_pair_device.sh · connect: devices/02_connect_device.sh"
    return 0
}

_bt_trim() { local s="$1"; s="${s#"${s%%[![:space:]]*}"}"; echo "${s%"${s##*[![:space:]]}"}"; }

_bt_matches() {    # 'any' · 'init=systemd' · 'pkg=apt,audio=pulseaudio' — every part must match
    local when="$1" part
    case "$when" in any|"*"|"") return 0 ;; esac
    IFS=',' read -ra parts <<< "$when"
    for part in "${parts[@]}"; do
        part="$(_bt_trim "$part")"
        [ "$(bt_env_get "${part%%=*}")" = "${part#*=}" ] || return 1
    done
}

bt_find_fix() {    # symptom → 0 + FIX_ACTION FIX_ARG FIX_ITEM · 1 = no line for it on this PC
    FIX_ACTION=""; FIX_ARG=""; FIX_ITEM="—"
    if [ ! -f "$BT_KNOWN_FIXES" ]; then bt_say warn "⚠ $BT_KNOWN_FIXES missing — no known fixes"; return 1; fi
    local sym when act item n=0
    while IFS='|' read -r sym when act item; do
        n=$((n + 1))
        [[ "$sym" =~ ^[[:space:]]*(#|$) ]] && continue
        if [ -z "$act" ]; then bt_say warn "⚠ known_fixes.conf:$n needs  symptom | when | action  — skipped"; continue; fi
        [ "$(_bt_trim "$sym")" = "$1" ] || continue
        _bt_matches "$(_bt_trim "$when")" || continue
        act="$(_bt_trim "$act")"
        FIX_ACTION="${act%% *}"; FIX_ARG=""; [[ "$act" == *" "* ]] && FIX_ARG="$(_bt_trim "${act#* }")"
        FIX_ITEM="$(_bt_trim "${item:-—}")"
        return 0
    done < "$BT_KNOWN_FIXES"
    return 1
}

bt_log_fix() {     # symptom  cause  fix  result  item
    if [ ! -f "$BT_FIX_LOG" ]; then
        printf '# FIX_LOG — every Bluetooth fix on any PC\n\n| Date | Environment | Symptom | Cause | Fix | Result | Item |\n|---|---|---|---|---|---|---|\n' > "$BT_FIX_LOG"
    fi
    printf '| %s | %s | %s | %s | %s | %s | %s |\n' "$(date '+%Y-%m-%d %H:%M')" "$(bt_env_line)" "$1" "$2" "$3" "$4" "$5" >> "$BT_FIX_LOG"
}
