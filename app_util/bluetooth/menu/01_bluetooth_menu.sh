#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 01_bluetooth_menu.sh — every Bluetooth script in one numbered menu: type a number, it runs
#
# What for    no paths to remember: the menu finds every numbered script (NN_*.sh) of every folder of
#             app_util/bluetooth/ by itself, shows them by folder with their one-line purpose, runs the one
#             you type, then comes back · q = quit. A new script or folder shows up with no edit.
# How         bash app_util/bluetooth/menu/01_bluetooth_menu.sh       (or the desktop icon: menu/02_…)
# Values      FOLDER_ORDER — which folders come first; any other folder follows in name order
# Test        bash app_util/bluetooth/menu/test_menu.sh                (fakes only)
# Story       PCMAKER-37 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
FOLDER_ORDER="check devices audio power adapter setup input files network backup open menu"

source "$(cd "$(dirname "$0")" && pwd)/../lib/bluetooth_common.sh"
bt_start "$@"
SELF="$(cd "$(dirname "$0")" && pwd)/$(basename "$0")"

# the menu: folder order first, then any other folder
folders=()
for f in $FOLDER_ORDER; do [ -d "$BT_DIR/$f" ] && folders+=("$f"); done
for d in "$BT_DIR"/*/; do f="$(basename "$d")"; [[ " $FOLDER_ORDER lib " == *" $f "* ]] || folders+=("$f"); done

purpose() { sed -n '3s/^# [^ ]* — //p' "$1"; }

show_menu() {
    ITEMS=()
    bt_title "Bluetooth — pc-maker"
    local f s n=0
    for f in "${folders[@]}"; do
        local found=0
        for s in "$BT_DIR/$f"/[0-9][0-9]_*.sh; do
            [ -e "$s" ] || continue
            [ "$s" = "$SELF" ] && continue
            [ $found = 0 ] && { printf '\n  %s%s/%s\n' "$CYAN" "$f" "$OFF"; found=1; }
            n=$((n + 1)); ITEMS+=("$s")
            printf '  %s%3d%s  %-34s %s%s%s\n' "$BOLD" $n "$OFF" "$(basename "$s" .sh)" "$DIM" "$(purpose "$s")" "$OFF"
        done
    done
    printf '\n  %s  q%s  quit\n' "$BOLD" "$OFF"
}

while :; do
    show_menu
    printf '\n  number? '
    read -r answer || { echo; exit 0; }                       # no more input → quit
    echo
    case "$answer" in
        q|Q|quit|exit) bt_say info "bye"; exit 0 ;;
    esac
    if [[ "$answer" =~ ^[0-9]+$ ]] && [ "$answer" -ge 1 ] && [ "$answer" -le ${#ITEMS[@]} ]; then
        script="${ITEMS[$((answer - 1))]}"
        bt_title "▶ ${script#"$BT_DIR"/}"
        bash "$script"
        bt_say info "↩ done (exit $?) — press Enter for the menu"
        read -r _ || exit 0
    else
        bt_say warn "⚠ '$answer' is not a number from the menu (1–${#ITEMS[@]}) or q"
    fi
done
