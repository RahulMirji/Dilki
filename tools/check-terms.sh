#!/usr/bin/env bash
# Vocabulary rules from docs/product/glossary.md and docs/adr/0002-product-name-and-currency.md.
#
#   "frndu" (the old product name) fails the build anywhere in the repository, except in:
#     - dated records, which keep the name of their time: docs/archive/, docs/engineering/handoffs/,
#       docs/adr/0001-*, docs/adr/memory.md
#     - the two documents that describe the rename: docs/adr/0002-*, docs/product/glossary.md
#     - this script
#     and except for four names that are not this repository's to change, wherever they appear:
#       frndu-design      the design repository, which the design/ submodule points to
#       frndu-prototype   the host that serves the design images (the render tool rewrites it by exact URL)
#       RahulMirji/Frndu  this repository's address, until its owner renames it
#       cd Frndu          the folder name a clone of that address creates
#   "coin" or "coins" (the old currency name) fails the build in the new code areas (apps/backend, apps/admin,
#   packages, infra, tools) and in the app's text files (apps/mobile/lib/l10n/*.arb).
#
# The icon named `coins` in the app's icon set is an icon name, not the currency, and it is not in a checked place.
# Run it from anywhere, or with `make check-terms`. Written for bash 3.2.
set -euo pipefail
cd "$(dirname "$0")/.."

status=0

# git grep exits 0 when it finds a match, 1 when it finds none, and 2 or more when it could not search at all (a bad
# pathspec or pattern, for example 128). Only 1 means clean. Any other code is an error, never a pass.

# Print the matches for one rule, and fail if there are any.
# usage: strict <label> <git grep options...> -- <paths...>
strict() {
  local label="$1"; shift
  local out code=0
  out="$(git grep -n "$@")" || code=$?
  case "$code" in
    0)
      printf 'FAIL  %s\n' "$label" >&2
      printf '%s\n' "$out" | sed 's/^/        /' >&2
      status=1
      ;;
    1) ;;
    *)
      printf 'ERROR  git grep could not search (exit %s) for the rule: %s\n' "$code" "$label" >&2
      status=1
      ;;
  esac
}

# The old product name. A line is an offender only if "frndu" is still there after the four allowed names are removed
# from it, so a line that mixes an allowed name with a real offender is still caught.
old_name() {
  local out code=0 line rest offenders=""
  out="$(git grep -n -i -e frndu -- . ':!design' ':!docs/archive' ':!docs/engineering/handoffs' \
    ':!docs/adr/0001-*' ':!docs/adr/0002-*' ':!docs/adr/memory.md' ':!docs/product/glossary.md' \
    ':!tools/check-terms.sh')" || code=$?
  case "$code" in
    1) return 0 ;;
    0) ;;
    *)
      printf 'ERROR  git grep could not search (exit %s) for the old product name\n' "$code" >&2
      status=1
      return 0
      ;;
  esac
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    rest="${line#*:}"   # drop "path:"
    rest="${rest#*:}"   # drop "number:"
    rest="$(printf '%s' "$rest" | sed -e 's/frndu-design//g' -e 's/frndu-prototype//g' -e 's#RahulMirji/Frndu##g' -e 's/cd Frndu//g')"
    if printf '%s' "$rest" | grep -q -i frndu; then offenders="$offenders$line
"; fi
  done <<EOF
$out
EOF
  if [ -n "$offenders" ]; then
    printf 'FAIL  the old product name "frndu" is still in the repository. Write Dilki (ADR-0002)\n' >&2
    printf '%s' "$offenders" | sed 's/^/        /' >&2
    status=1
  fi
}

new_areas="apps/backend apps/admin packages infra tools"
# This script names the words on purpose.
self=':!tools/check-terms.sh'

old_name
# shellcheck disable=SC2086  # $new_areas is a list of paths, split on purpose
strict 'the retired word "coins" is in a new code area. The currency is diamonds (ADR-0002)' \
  -i -w -E -e 'coins?' -- $new_areas "$self"
strict 'the retired word "coins" is in the app copy. The currency is diamonds (ADR-0002)' \
  -i -w -E -e 'coins?' -- 'apps/mobile/lib/l10n/*.arb'

if [ "$status" -eq 0 ]; then echo "terms: ok"; fi
exit "$status"
