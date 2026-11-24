#!/usr/bin/env bash
# ShellCheck for every shell script that git tracks: files that end in .sh, and files whose first line is a
# bash or sh shebang (infra/stack/dc has no extension). Settings are in .shellcheckrc.
# The wrapper scripts that Flutter and Gradle own, under apps/mobile/android and apps/mobile/ios, are skipped.
# Run it from anywhere, or with `make check-shell`. Written for bash 3.2.
set -euo pipefail
cd "$(dirname "$0")/.."

if ! command -v shellcheck >/dev/null 2>&1; then
  echo "FAIL  shellcheck is not installed. Install it: brew install shellcheck" >&2
  exit 1
fi

scripts=""
while IFS= read -r f; do
  case "$f" in apps/mobile/android/*|apps/mobile/ios/*) continue ;; esac
  [ -f "$f" ] || continue
  case "$f" in
    *.sh) scripts="$scripts$f
"; continue ;;
  esac
  # First line of a text file. `grep -I` prints nothing for a binary file. A trailing CR is matched by the `*`.
  first="$(LC_ALL=C grep -I -m 1 '' "$f" 2>/dev/null || true)"
  case "$first" in
    '#!/usr/bin/env bash'*|'#!/bin/bash'*|'#!/usr/bin/env sh'*|'#!/bin/sh'*) scripts="$scripts$f
" ;;
  esac
done <<EOF
$(git ls-files)
EOF

if [ -z "$scripts" ]; then
  echo "FAIL  no shell scripts found, which is not expected" >&2
  exit 1
fi

count="$(printf '%s' "$scripts" | grep -c . || true)"
if printf '%s' "$scripts" | tr '\n' '\0' | xargs -0 shellcheck; then
  echo "shell: ok ($count scripts)"
else
  exit 1
fi
