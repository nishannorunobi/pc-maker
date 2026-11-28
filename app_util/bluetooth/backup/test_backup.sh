#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# test_backup.sh — auto tests of app_util/bluetooth/backup/ (pairings backup + restore)
#
# Checks      B1 backup → a dated tar.gz holding bluetooth/<adapter>/<device> + devices.conf copy · B2 no pairings →
#             nothing · B3 restore yes → pairings replaced, the ones of now saved first, service stop + start ·
#             B4 a backup from another adapter → moved to this adapter · B5 restore no → nothing · B6 no backup · B7 scripts
# How         bash app_util/bluetooth/backup/test_backup.sh
# Safe        a fake PC: a fake /var/lib/bluetooth under a temp root, a temp backup folder
# Story       PCMAKER-109 · test item PCMAKER-112
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
source "$HERE/../lib/bluetooth_common.sh"
source "$HERE/../lib/fake_pc.sh"
bt_start "$@"
has() { [[ "$FAKE_OUT" == *"$1"* ]]; }
r() { "$@"; echo $?; }
HERE_ADAPTER="AA:BB:CC:DD:EE:FF"; SONY="AA:BB:CC:11:22:33"
new() { fake_pc_new service=enabled active=1 "$@"; FAKE_ENV=(BT_BACKUP_DIR="$FAKE/backups" BT_DEVICES_CONF="$FAKE/devices.conf")
        mkdir -p "$FAKE/root/var/lib/bluetooth/$HERE_ADAPTER/$SONY"; echo "[LinkKey] Key=SONYKEY" > "$FAKE/root/var/lib/bluetooth/$HERE_ADAPTER/$SONY/info"; }
backups() { ls "$FAKE/backups" 2>&1; }
t_start "test_backup — app_util/bluetooth/backup/ on a fake PC"

new; echo "Sony | $SONY | audio" > "$FAKE/devices.conf"; fake_run "$HERE/01_backup_pairings.sh"; f="$(ls "$FAKE"/backups/*.tar.gz 2>&1 | head -n 1)"
t_check "B1 backup → bluetooth_pairings_<date>.tar.gz with bluetooth/<adapter>/<device>/info + devices.conf copy" \
    "$(r eval '[ $FAKE_RC = 0 ] && tar tzf "$f" | grep -q "bluetooth/$HERE_ADAPTER/$SONY/info" && ls "$FAKE/backups" | grep -q "\.devices\.conf$"')"; fake_cleanup

fake_pc_new; FAKE_ENV=(BT_BACKUP_DIR="$FAKE/backups"); fake_run "$HERE/01_backup_pairings.sh"
t_check "B2 backup: no pairings → nothing to back up" "$(r eval '[ $FAKE_RC = 0 ] && has "nothing to back up"')"; fake_cleanup

new; echo "Sony | $SONY | audio" > "$FAKE/devices.conf"; fake_run "$HERE/01_backup_pairings.sh"
echo "[LinkKey] Key=CHANGED" > "$FAKE/root/var/lib/bluetooth/$HERE_ADAPTER/$SONY/info"; rm "$FAKE/devices.conf"; sleep 1
FAKE_INPUT="1\nyes\n"; fake_run "$HERE/02_restore_pairings.sh"
t_check "B3 restore yes → the pairing back · devices.conf back · the ones of now saved first · service stop + start" \
    "$(r eval '[ $FAKE_RC = 0 ] && grep -q SONYKEY "$FAKE/root/var/lib/bluetooth/$HERE_ADAPTER/$SONY/info" && [ -f "$FAKE/devices.conf" ] && backups | grep -q _before_restore && fake_called "sudo systemctl stop bluetooth" && fake_called "sudo systemctl start bluetooth"')"; fake_cleanup

new; mv "$FAKE/root/var/lib/bluetooth/$HERE_ADAPTER" "$FAKE/root/var/lib/bluetooth/00:11:22:33:44:99"; fake_run "$HERE/01_backup_pairings.sh"; rm -r "$FAKE/root/var/lib/bluetooth"
FAKE_INPUT="1\nyes\n"; fake_run "$HERE/02_restore_pairings.sh"
t_check "B4 restore a backup of another adapter → ⚠ + pairings moved to this adapter ($HERE_ADAPTER)" \
    "$(r eval '[ $FAKE_RC = 0 ] && has "moving the pairings over" && [ -f "$FAKE/root/var/lib/bluetooth/$HERE_ADAPTER/$SONY/info" ]')"; fake_cleanup

new; fake_run "$HERE/01_backup_pairings.sh"; n="$(fake_calls | wc -l)"; FAKE_INPUT="1\nno\n"; fake_run "$HERE/02_restore_pairings.sh"
t_check "B5 restore: no → nothing changed · no sudo" "$(r eval '[ $FAKE_RC = 0 ] && has "nothing changed" && ! tail -n +$((n + 1)) "$FAKE/calls.log" | grep -q "^sudo"')"; fake_cleanup

new; fake_run "$HERE/02_restore_pairings.sh"
t_check "B6 restore: no backup → 'make one: backup/01_backup_pairings.sh' · exit 1" "$(r eval '[ $FAKE_RC = 1 ] && has 01_backup_pairings.sh')"; fake_cleanup

t_scripts_ok "$HERE" "B7"
t_done
