#!/usr/bin/env bash
# Rules for the documents in this repository. Run it from anywhere, or with `make check-docs`.
#
#   1. docs/ holds Markdown and images only. No scripts, no code, no data files.
#   2. Every Markdown file name in docs/ is unique, because documents cite each other by bare name.
#      README.md may repeat.
#   3. Code fences are balanced in every Markdown file, so one stray fence cannot swallow the rest of a page.
#   4. Links and #anchors between files resolve. lychee runs offline: it checks files, never the network,
#      so the result does not change from day to day.
#
# It checks the files git tracks, so a laptop and CI see the same set. `git add` a new file to include it.
# Written for bash 3.2, which is what macOS ships.
set -euo pipefail
cd "$(dirname "$0")/.."

status=0
fail() { printf 'FAIL  %s\n' "$*" >&2; status=1; }

docs_files="$(git ls-files docs)"
md_files="$(git ls-files '*.md')"

# 1. Markdown and images only
bad="$(printf '%s\n' "$docs_files" | grep -v -i -E '\.(md|png|jpe?g|gif|svg|webp)$' || true)"
if [ -n "$bad" ]; then
  fail "docs/ holds Markdown and images only. Move these to infra/, tools/ or an app:"
  printf '%s\n' "$bad" | sed 's/^/        /' >&2
fi

# 2. unique Markdown names in docs/
dups="$(printf '%s\n' "$docs_files" | grep -E '\.md$' | sed 's#.*/##' | grep -v '^README\.md$' | sort | uniq -d || true)"
if [ -n "$dups" ]; then
  fail "these Markdown names appear more than once under docs/ (documents cite each other by bare name):"
  printf '%s\n' "$dups" | sed 's/^/        /' >&2
fi

# 3. balanced code fences
while IFS= read -r f; do
  [ -n "$f" ] || continue
  n="$(grep -c -E '^[[:space:]]*(```|~~~)' "$f" || true)"
  if [ $((n % 2)) -ne 0 ]; then fail "$f has an odd number of code fences ($n)"; fi
done <<EOF
$md_files
EOF

# 4. links and anchors
if command -v lychee >/dev/null 2>&1; then
  if ! printf '%s\n' "$md_files" | tr '\n' '\0' \
      | xargs -0 lychee --offline --no-progress --include-fragments --format compact; then
    status=1
  fi
else
  fail "lychee is not installed, so links were not checked. Install it: brew install lychee"
fi

if [ "$status" -eq 0 ]; then echo "docs: ok ($(printf '%s\n' "$md_files" | wc -l | tr -d ' ') Markdown files)"; fi
exit "$status"
