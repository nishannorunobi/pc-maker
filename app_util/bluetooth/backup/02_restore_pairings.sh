#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 02_restore_pairings.sh — bring the pairings back from a backup
#
# What for    after a reinstall / purge / new PC: pick a backup → every device it had is paired again (a different adapter is handled: the pairings move to this PC's adapter)
# Where       pc-maker/backups/bluetooth/ (git-ignored) — never deleted by these scripts
# How         bash app_util/bluetooth/backup/02_restore_pairings.sh   (asks your sudo password inside the run)
# Safe        asks you to type yes · the pairings of now are saved first (…_before_restore)
# Test        bash app_util/bluetooth/backup/test_backup.sh           (fakes only)
# Story       PCMAKER-109 · epic PCMAKER-20
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
PAIRINGS_DIR="/var/lib/bluetooth"
source "$(cd "$(dirname "$0")" && pwd)/../lib/bluetooth_common.sh"
source "$(cd "$(dirname "$0")" && pwd)/../lib/devices_common.sh"
bt_start "$@"
bt_environment
BACKUP_DIR="${BT_BACKUP_DIR:-$PCMAKER/backups/bluetooth}"
pairings="$BT_ROOT$PAIRINGS_DIR"

mkdir -p "$BACKUP_DIR"
shopt -s nullglob; all=("$BACKUP_DIR"/bluetooth_pairings_*.tar.gz); shopt -u nullglob
files=(); for ((i = ${#all[@]} - 1; i >= 0; i--)); do files+=("${all[$i]}"); done      # dated names: newest last → first
[ ${#files[@]} -gt 0 ] || { bt_say fail "✗ no backup in $BACKUP_DIR — make one: bash app_util/bluetooth/backup/01_backup_pairings.sh"; exit 1; }
PICK_LINES=(); for f in "${files[@]}"; do PICK_LINES+=("$f|$(basename "$f")"); done
bt_pick "Backups (newest first)"; file="$PICK_MAC"
bt_confirm "the pairings of this PC are replaced by $(basename "$file") (the ones of now are saved first)"
rc=0
if [ -d "$pairings" ]; then
    safety="$BACKUP_DIR/bluetooth_pairings_$(date +%Y-%m-%d_%H%M%S)_before_restore.tar.gz"
    bt_run_live --sudo tar czf "$safety" -C "$(dirname "$pairings")" "$(basename "$pairings")" && bt_run_live --sudo chown "$(id -u):$(id -g)" "$safety"
fi
bt_do_action service.stop bluetooth || rc=1
bt_run_live --sudo rm -rf "$pairings" || rc=1
bt_run_live --sudo mkdir -p "$(dirname "$pairings")" || rc=1
bt_run_live --sudo tar xzf "$file" -C "$(dirname "$pairings")" || rc=1
# the pairings live in a folder named after the adapter's address — another adapter → move them to this one
bt_do_action service.start bluetooth || rc=1
bt_wait_adapter || true
bt_run bluetoothctl show; here="$(sed -n 's/^Controller \([0-9A-F:]*\).*/\1/p' <<< "$BT_OUT")"
dirs=(); for d in "$pairings"/*:*; do [ -d "$d" ] && dirs+=("$(basename "$d")"); done
if [ -n "$here" ] && [ ${#dirs[@]} = 1 ] && [ "${dirs[0]}" != "$here" ]; then
    bt_say warn "⚠ the backup is from adapter ${dirs[0]}, this PC has $here — moving the pairings over"
    bt_do_action service.stop bluetooth || rc=1
    bt_run_live --sudo mv "$pairings/${dirs[0]}" "$pairings/$here" || rc=1
    bt_do_action service.start bluetooth || rc=1
fi
conf="${file%.tar.gz}.devices.conf"
[ -f "$conf" ] && { mkdir -p "$(dirname "$BT_DEVICES_CONF")"; cp "$conf" "$BT_DEVICES_CONF"; bt_say ok "✓ devices.conf restored"; }
[ $rc = 0 ] && bt_say ok "✓ pairings restored — connect: bash app_util/bluetooth/devices/02_connect_device.sh" || bt_say fail "✗ something failed (shown above)"
exit $rc
