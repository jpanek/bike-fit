#!/usr/bin/env bash
# File: scripts/update.sh
# Purpose: Update the app on the server: git pull, install requirements, gracefully reload
#          gunicorn (no sudo, no downtime: new workers start before the old ones stop), and
#          check that the login page answers. Run it as the user that runs the app:
#
#   ./scripts/update.sh                 pull, install, reload, check
#   ./scripts/update.sh --reload-only   skip the pull (after applying a migration by hand)
#
# It stops, before reloading, when the pulled changes include sql/ or seed/ files: a database
# migration or new data may be waiting. Apply it (python seed/run_sql.py <file>), then run
# this script again with --reload-only.
# SERVICE (default bike-fit) is the systemd service whose main process is gunicorn's master.

set -euo pipefail
cd "$(dirname "$0")/.."
SERVICE="${SERVICE:-bike-fit}"
fail() { echo "UPDATE STOPPED: $*" >&2; exit 1; }

PID=$(systemctl show -p MainPID --value "$SERVICE" 2>/dev/null || true)
[ -n "$PID" ] && [ "$PID" != 0 ] || fail "service '$SERVICE' is not running."
ARGS=$(ps -o args= -p "$PID")
case "$ARGS" in *gunicorn*) ;; *) fail "the main process of '$SERVICE' is not gunicorn, so a reload would not work.";; esac
BIND=$(echo "$ARGS" | grep -o -- '--bind [^ ]*' | cut -d' ' -f2 || true)
[ -n "$BIND" ] || fail "cannot read --bind from the gunicorn command line."

if [ "${1:-}" != "--reload-only" ]; then
  git diff --quiet && git diff --cached --quiet || fail "the app folder has uncommitted changes."
  OLD=$(git rev-parse HEAD)
  git pull --ff-only || fail "git pull failed (not a plain fast-forward?). Nothing was reloaded."
  NEW=$(git rev-parse HEAD)
  ./venv/bin/pip install -q -r requirements.txt || fail "pip install failed. Nothing was reloaded."
  if [ "$OLD" != "$NEW" ]; then
    PENDING=$(git diff --name-only "$OLD" "$NEW" -- sql seed)
    if [ -n "$PENDING" ]; then
      echo "UPDATE STOPPED: the new code is pulled, but a database migration or new data may be pending:" >&2
      echo "$PENDING" | sed 's/^/  /' >&2
      echo "Apply what is needed (python seed/run_sql.py <file>), then run: ./scripts/update.sh --reload-only" >&2
      echo "The running app was not reloaded and still runs the old code." >&2
      exit 2
    fi
  fi
fi

./venv/bin/python -c "import wsgi" || fail "the new code does not start (see the error above). Nothing was reloaded."

BEFORE=$(pgrep -P "$PID" | sort | tr '\n' ' ')
kill -HUP "$PID" || fail "could not send the reload signal to $PID."
for _ in $(seq 1 30); do
  sleep 1
  AFTER=$(pgrep -P "$PID" | sort | tr '\n' ' ')
  [ -n "$AFTER" ] && [ -z "$(comm -12 <(echo "$BEFORE" | tr ' ' '\n' | sort) <(echo "$AFTER" | tr ' ' '\n' | sort) | grep .)" ] && break
  AFTER=""
done
[ -n "${AFTER:-}" ] || fail "the new workers did not start in 30 s. Look: journalctl -u $SERVICE -n 40 --no-pager"
systemctl is-active --quiet "$SERVICE" || fail "service '$SERVICE' is not active after the reload."
CODE=$(curl -s -o /dev/null -m 10 -w '%{http_code}' "http://$BIND/login" || true)
[ "$CODE" = 200 ] || fail "the login page answered $CODE instead of 200. Look: journalctl -u $SERVICE -n 40 --no-pager"
echo "Updated to $(git rev-parse --short HEAD); reloaded, login page OK."
