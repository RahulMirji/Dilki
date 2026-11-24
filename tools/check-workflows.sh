#!/usr/bin/env bash
# Lints the GitHub Actions workflow files with actionlint. When ShellCheck is installed, actionlint also runs it
# on the `run:` steps. Run this from anywhere, or with `make check-workflows`.
set -euo pipefail
cd "$(dirname "$0")/.."

if ! command -v actionlint >/dev/null 2>&1; then
  echo "FAIL  actionlint is not installed. Install it: brew install actionlint" >&2
  exit 1
fi

actionlint
echo "workflows: ok"
