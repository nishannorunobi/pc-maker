#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# 01_backup_pairings.sh — keep a copy of every pairing (and devices.conf)
#
# What for    before a reinstall, a purge (setup/04) or a new PC: every paired device comes back with backup/02_restore_pairings.sh — no pairing again
# Where       pc-maker/backups/bluetooth/ (git-ignored) — never deleted by these scripts
# How         bash app_util/bluetooth/backup/01_backup_pairings.sh   (asks your sudo password inside the run)
# Safe        makes a NEW dated file each time, old ones stay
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

[ -d "$pairings" ] || { bt_say ok "✓ nothing to back up — no pairings on this PC ($PAIRINGS_DIR)"; exit 0; }
mkdir -p "$BACKUP_DIR"
file="$BACKUP_DIR/bluetooth_pairings_$(date +%Y-%m-%d_%H%M%S).tar.gz"
bt_title "Back up the pairings"
bt_run_live --sudo tar czf "$file" -C "$(dirname "$pairings")" "$(basename "$pairings")" || { bt_say fail "✗ backup failed (shown above)"; exit 1; }
bt_run_live --sudo chown "$(id -u):$(id -g)" "$file"
[ -f "$BT_DEVICES_CONF" ] && cp "$BT_DEVICES_CONF" "${file%.tar.gz}.devices.conf"
bt_say ok "✓ saved: $file ($(du -h "$file" | cut -f1))"
bt_say info "restore: bash app_util/bluetooth/backup/02_restore_pairings.sh"
