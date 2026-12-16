#!/usr/bin/env bash
# Exercise the built admin UI against real APIs and a randomly named disposable database.
# Run in a clean checkout: Next.js generates its own type and build output.
set -euo pipefail
cd "$(dirname "$0")/.."
temporary="$(mktemp -d "${TMPDIR:-/tmp}/dilki-admin-browser-run.XXXXXX")"
fixture_pid=""
admin_pid=""
cleanup() {
  local status=$?
  local fixture_status=0
  trap - EXIT
  if [ -n "$admin_pid" ]; then
    kill "$admin_pid" 2>/dev/null || true
    wait "$admin_pid" 2>/dev/null || true
  fi
  if [ -n "$fixture_pid" ]; then
    kill "$fixture_pid" 2>/dev/null || true
    wait "$fixture_pid" 2>/dev/null || fixture_status=$?
    if [ "$fixture_status" -ne 0 ] && [ "$status" -eq 0 ]; then
      echo "Disposable admin fixture cleanup failed." >&2
      status=1
    fi
  fi
  rm -rf "$temporary"
  exit "$status"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

export ADMIN_BROWSER_FIXTURE_FILE="$temporary/fixture.json"
export ADMIN_BASE_PATH="${ADMIN_BASE_PATH:-/admin-browser-7d1afc5d29bc413587f75bed690a6a5d}"
pnpm backend:build
node apps/backend/dist/test/admin-browser-fixture.js > "$temporary/backend.log" 2>&1 &
fixture_pid=$!
attempt=0
while [ ! -s "$ADMIN_BROWSER_FIXTURE_FILE" ]; do
  if ! kill -0 "$fixture_pid" 2>/dev/null; then
    cat "$temporary/backend.log" >&2
    echo "Disposable admin browser backend failed to start." >&2
    exit 1
  fi
  attempt=$((attempt + 1))
  if [ "$attempt" -gt 120 ]; then
    cat "$temporary/backend.log" >&2
    echo "Disposable admin browser backend did not become ready." >&2
    exit 1
  fi
  sleep 1
done
export ADMIN_API_URL
ADMIN_API_URL="$(node -e 'const fs=require("node:fs"); const f=JSON.parse(fs.readFileSync(process.env.ADMIN_BROWSER_FIXTURE_FILE)); if(new URL(f.api_url).hostname!=="127.0.0.1")process.exit(1); process.stdout.write(f.api_url)')"
admin_browser_port="$(node -e 'const s=require("node:net").createServer();s.listen(0,"127.0.0.1",()=>{process.stdout.write(String(s.address().port));s.close()})')"
export ADMIN_BROWSER_URL="http://127.0.0.1:$admin_browser_port"
pnpm admin:build
# Run Next directly, so the tracked PID owns the server and cleanup cannot leave a package-manager child running.
node apps/admin/node_modules/next/dist/bin/next start apps/admin --hostname 127.0.0.1 --port "$admin_browser_port" > "$temporary/admin.log" 2>&1 &
admin_pid=$!
attempt=0
until curl --fail --silent --max-time 2 "$ADMIN_BROWSER_URL$ADMIN_BASE_PATH/login" > /dev/null; do
  if ! kill -0 "$admin_pid" 2>/dev/null; then
    cat "$temporary/admin.log" >&2
    echo "Admin browser server failed to start." >&2
    exit 1
  fi
  attempt=$((attempt + 1))
  if [ "$attempt" -gt 60 ]; then
    cat "$temporary/admin.log" >&2
    echo "Admin browser server did not become ready." >&2
    exit 1
  fi
  sleep 1
done
if [ "${CI:-false}" = true ]; then
  pnpm --filter @dilki/admin exec playwright install --with-deps chromium
else
  pnpm --filter @dilki/admin exec playwright install chromium
fi
pnpm --filter @dilki/admin test:browser:ci
