#!/usr/bin/env bash
# Scans the whole git history of this repository for secrets, with gitleaks. Run it from anywhere, or with
# `make check-secrets`. It reads commits, so an untracked file such as infra/stack/env/local.env is not scanned
# (and it must never be committed: .gitignore excludes it).
#
# A false alarm is silenced by adding its fingerprint to .gitleaksignore, with a comment that says why.
# A real secret is rotated first and cleaned from the code second (SECURITY.md).
#
# A shallow clone has only part of the history, and a scan of part of the history proves nothing, so this refuses
# to run on one. In CI use `fetch-depth: 0`.
set -euo pipefail
cd "$(dirname "$0")/.."

if ! command -v gitleaks >/dev/null 2>&1; then
  echo "FAIL  gitleaks is not installed. Install it: brew install gitleaks" >&2
  exit 1
fi

if [ "$(git rev-parse --is-shallow-repository)" = "true" ]; then
  echo "FAIL  this clone is shallow, so the history is incomplete. Fetch it all: git fetch --unshallow" >&2
  exit 1
fi

gitleaks git --no-banner --redact --verbose .
echo "secrets: ok"
