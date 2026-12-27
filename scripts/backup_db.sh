#!/usr/bin/env bash
# File: scripts/backup_db.sh
# Purpose: Daily backup of the database running in the bike-fit-db container.
#          Writes a compressed dump to $BACKUP_DIR (default ~/backups/bike-fit) and keeps the
#          last $KEEP_DAYS days (default 14). Run from cron; the log gets one "ok" line per
#          step, or a "FAILED" line on stderr when a step fails.
#
#          Off-site copy: when BACKUP_OFFSITE_HOST (user@host) is set in the environment or in
#          .env, each dump is also encrypted with gpg (passphrase in ~/.bikefit_backup_pass) into
#          $BACKUP_DIR/offsite and that folder is mirrored with rsync over the key
#          ~/.ssh/bikefit_backup, so the other machine holds the same last $KEEP_DAYS days.
#          The key should be restricted on that machine to one folder (rrsync). Decrypt with:
#            gpg --batch --pinentry-mode loopback --passphrase-file ~/.bikefit_backup_pass -d FILE.gpg > FILE.dump
#
#   restore into a scratch database to check a dump:
#     docker exec bike-fit-db createdb -U bike_fit scratch_restore
#     docker exec -i bike-fit-db pg_restore -U bike_fit -d scratch_restore --no-owner --no-acl < DUMPFILE
#     docker exec bike-fit-db dropdb -U bike_fit scratch_restore

set -euo pipefail
trap 'echo "$(date -Is) bike-fit backup FAILED (line $LINENO)" >&2' ERR
umask 077
cd "$(dirname "$0")/.."
DIR="${BACKUP_DIR:-$HOME/backups/bike-fit}"
KEEP_DAYS="${KEEP_DAYS:-14}"
mkdir -p "$DIR"
OUT="$DIR/bike_fit-$(date +%Y%m%d-%H%M%S).dump"
if ! docker exec bike-fit-db pg_dump -U bike_fit -d bike_fit -Fc --no-owner --no-acl > "$OUT.part"; then
  rm -f "$OUT.part"; exit 1
fi
mv "$OUT.part" "$OUT"
find "$DIR" -name 'bike_fit-*.dump' -mtime +"$KEEP_DAYS" -delete
echo "$(date -Is) backup ok: $OUT ($(du -h "$OUT" | cut -f1))"

HOST="${BACKUP_OFFSITE_HOST:-$(grep -E '^BACKUP_OFFSITE_HOST=' .env 2>/dev/null | cut -d= -f2 || true)}"
if [ -n "$HOST" ]; then
  STAGE="$DIR/offsite"
  mkdir -p "$STAGE"; chmod 700 "$STAGE"
  gpg --batch --yes --pinentry-mode loopback --passphrase-file "$HOME/.bikefit_backup_pass" \
      --symmetric --cipher-algo AES256 -o "$STAGE/$(basename "$OUT").gpg" "$OUT"
  find "$STAGE" -name 'bike_fit-*.dump.gpg' -mtime +"$KEEP_DAYS" -delete
  rsync -a --delete -e "ssh -i $HOME/.ssh/bikefit_backup -o IdentitiesOnly=yes -o BatchMode=yes" "$STAGE/" "$HOST":/
  echo "$(date -Is) off-site copy ok"
fi
