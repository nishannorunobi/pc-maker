#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 02_fix_bluetooth.sh — fix Bluetooth on this PC with the fixes this project knows
#
# What for    headphones won't connect, no Bluetooth icon, "no adapter" … — runs the checks, and for each FAIL
#             the first matching line of known_fixes.conf (service on · radio unblock · driver · package …),
#             checks again after each fix, writes every try into app_util/bluetooth/FIX_LOG.md
# How         bash app_util/bluetooth/check/02_fix_bluetooth.sh         (asks your sudo password inside the run)
# Safe        twice: all PASS → "nothing to do" · a FAIL with no known fix → says so (bring it to Claude)
# Errors      exit 0 = Bluetooth ready · exit 1 = something still FAILs (the screen says what)
# New fix     one line in check/known_fixes.conf — no code change
# Test        bash app_util/bluetooth/check/test_check.sh            (fakes only)
# Story       PCMAKER-21 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
source "$(cd "$(dirname "$0")" && pwd)/../lib/bluetooth_common.sh"
source "$(cd "$(dirname "$0")" && pwd)/checks.sh"
bt_start "$@"

bt_environment
bt_check_all
if bt_show; then bt_say ok "nothing to do"; exit 0; fi

# each FAIL once, in check order: its known fix → run it → check everything again (one fix may solve several)
tried=" "
while :; do
    next=""
    for i in "${!ROW_NAME[@]}"; do
        if [ "${ROW_OK[$i]}" = "fail" ] && [[ "$tried" != *" ${ROW_SYM[$i]} "* ]]; then next=$i; break; fi
    done
    [ -z "$next" ] && break
    name="${ROW_NAME[$next]}"; text="${ROW_TEXT[$next]}"; symptom="${ROW_SYM[$next]}"
    tried+="$symptom "
    bt_title "Fix: $name — $text"

    if ! bt_find_fix "$symptom"; then
        bt_say fail "no known fix for '$symptom' on $(bt_env_line)"
        bt_say info "bring this screen + the log to Claude → the fix becomes a known_fixes.conf line"
        bt_log_fix "$symptom" "$text" "no known fix" open "—"
        continue
    fi

    bt_say info "known fix: $FIX_ACTION $FIX_ARG   ($FIX_ITEM)"
    bt_do_action "$FIX_ACTION" "$FIX_ARG"; done_rc=$?
    bt_check_all
    still=no
    for i in "${!ROW_NAME[@]}"; do
        [ "${ROW_SYM[$i]}" = "$symptom" ] && [ "${ROW_OK[$i]}" = "fail" ] && still=yes
    done
    if [ "$FIX_ACTION" = "advice" ]; then result="advice shown"
    elif [ $still = no ]; then result="fixed"
    elif [ $done_rc = 0 ]; then result="ran, still FAIL"
    else result="failed"; fi
    if [ "$result" = "fixed" ]; then bt_say ok "$result"; else bt_say fail "$result"; fi
    fix="$FIX_ACTION"; [ "$FIX_ACTION" = "advice" ] || fix="$FIX_ACTION $FIX_ARG"
    bt_log_fix "$symptom" "$text" "$fix" "$result" "$FIX_ITEM"
done

bt_show
