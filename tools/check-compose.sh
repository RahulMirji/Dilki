#!/usr/bin/env bash
# Checks that the Compose stack in infra/stack parses and merges: the base file alone, and the base file with each
# compose.<env>.yaml override, using the example env file, so every required variable has a value. It starts nothing.
#
#   tools/check-compose.sh              skips with a notice when docker compose is missing (a laptop with no Docker)
#   tools/check-compose.sh --require    fails when docker compose is missing (CI)
#
# Run it from anywhere, or with `make check-compose`. Written for bash 3.2.
set -euo pipefail
cd "$(dirname "$0")/.."

require=0
case "${1:-}" in
  '') ;;
  --require) require=1 ;;
  *) echo "usage: tools/check-compose.sh [--require]" >&2; exit 2 ;;
esac

if ! command -v docker >/dev/null 2>&1 || ! docker compose version >/dev/null 2>&1; then
  if [ "$require" -eq 1 ]; then
    echo "FAIL  docker compose is required here and was not found" >&2
    exit 1
  fi
  echo "compose: skipped (docker compose not found here; CI runs this check)"
  exit 0
fi

cd infra/stack
compose() { docker compose --project-directory . --env-file env/local.env.example "$@"; }

compose -f compose.yaml config -q
echo "compose: compose.yaml ok"
for override in compose.*.yaml; do
  [ -f "$override" ] || continue
  compose -f compose.yaml -f "$override" config -q
  echo "compose: compose.yaml + $override ok"
done
