#!/usr/bin/env bash
# Vocabulary rules from docs/product/glossary.md and docs/adr/0002-product-name-and-currency.md.
#
#   Fails when a retired word appears in a place that must already be clean:
#     "frndu" (the old product name) and "coin" or "coins" (the old currency name)
#       in apps/backend, apps/admin, packages, infra and tools, which are the new code areas;
#     "coin" or "coins" also in the app's UI copy (the .arb files).
#   Reports, and never fails on: how much "frndu" is left in the older areas, so the rename backlog stays visible.
#
# The icon named `coins` in the app's icon set is an icon name, not the currency, and it is not in a checked place.
# Run it from anywhere, or with `make check-terms`. Written for bash 3.2.
set -euo pipefail
cd "$(dirname "$0")/.."

status=0

# Print the matches for one rule, and fail if there are any.
# git grep exits 0 when it finds a match, 1 when it finds none, and 2 or more when it could not search at all (a bad
# pathspec or pattern, for example 128). Only 1 means clean. Any other code is an error, never a pass.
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

new_areas="apps/backend apps/admin packages infra tools"
# This script names the words on purpose.
self=':!tools/check-terms.sh'

# shellcheck disable=SC2086  # $new_areas is a list of paths, split on purpose
strict 'the old product name "frndu" is in a new code area. Write Dilki (ADR-0002)' \
  -i -e frndu -- $new_areas "$self"
# shellcheck disable=SC2086
strict 'the retired word "coins" is in a new code area. The currency is diamonds (ADR-0002)' \
  -i -w -E -e 'coins?' -- $new_areas "$self"
strict 'the retired word "coins" is in the app copy. The currency is diamonds (ADR-0002)' \
  -i -w -E -e 'coins?' -- 'apps/mobile/lib/l10n/*.arb'

# The rename backlog: informational. The two documents that describe the rename name the old word on purpose, so
# they are not counted.
backlog() {
  local area="$1" lines files
  lines="$(git grep -i -c -e frndu -- "$area" ':!docs/adr/0002-*' ':!docs/product/glossary.md' 2>/dev/null \
    | awk -F: '{s += $NF} END {print s + 0}')"
  files="$(git grep -i -l -e frndu -- "$area" ':!docs/adr/0002-*' ':!docs/product/glossary.md' 2>/dev/null \
    | wc -l | tr -d ' ')"
  printf '  %-12s %6s lines in %4s files\n' "$area" "$lines" "$files"
}
echo "rename backlog (informational, ADR-0002), the old name \"frndu\" still in:"
backlog apps/mobile
backlog docs

if [ "$status" -eq 0 ]; then echo "terms: ok"; fi
exit "$status"
