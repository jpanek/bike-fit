#!/usr/bin/env bash
# File: scripts/backup_db.sh
# Purpose: Daily backup of the database running in the bike-fit-db container.
#          Writes a compressed dump to $BACKUP_DIR (default ~/backups/bike-fit) and keeps the
#          last $KEEP_DAYS days (default 14). Run from cron; it prints nothing unless it fails.
#
#   restore into a scratch database to check a dump:
#     docker exec bike-fit-db createdb -U bike_fit scratch_restore
#     docker exec -i bike-fit-db pg_restore -U bike_fit -d scratch_restore --no-owner --no-acl < DUMPFILE
#     docker exec bike-fit-db dropdb -U bike_fit scratch_restore

set -euo pipefail
umask 077
DIR="${BACKUP_DIR:-$HOME/backups/bike-fit}"
KEEP_DAYS="${KEEP_DAYS:-14}"
mkdir -p "$DIR"
OUT="$DIR/bike_fit-$(date +%Y%m%d-%H%M%S).dump"
if ! docker exec bike-fit-db pg_dump -U bike_fit -d bike_fit -Fc --no-owner --no-acl > "$OUT.part"; then
  rm -f "$OUT.part"; echo "bike-fit backup FAILED" >&2; exit 1
fi
mv "$OUT.part" "$OUT"
find "$DIR" -name 'bike_fit-*.dump' -mtime +"$KEEP_DAYS" -delete
