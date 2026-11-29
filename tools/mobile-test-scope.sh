#!/usr/bin/env bash
# Chooses the Flutter tests that a pull request runs. tools/check-mobile.sh calls it before `flutter test`.
#
# Standard output is either the single line ALL (run the whole suite) or a sorted list of test files, one per line,
# relative to apps/mobile (for example test/unit/foo_test.dart). One summary line goes to standard error. Any doubt,
# and any failure, answers ALL: running too much costs minutes, running too little can hide a failure.
#
#   MOBILE_TEST_SCOPE    `scoped` turns scoping on. Anything else, or unset, answers ALL, so `make mobile-check`
#                        runs the full suite.
#   MOBILE_TEST_BASE     the git revision to compare with. CI sets HEAD^1 (the base side of the merge commit),
#                        locally use for example origin/dev. A change is anything since the merge base with HEAD:
#                        commits, uncommitted edits and, outside GitHub Actions, untracked files.
#   MOBILE_TEST_CHANGED  a hook for testing this script: newline-separated changed paths, relative to the repository
#                        root, used instead of git.
#
# The rules:
#   1. Only these paths count: apps/mobile/, packages/contracts/clients/dart/, tools/check-mobile.sh,
#      tools/test-check-mobile.sh, tools/mobile-test-scope.sh, tools/mobile-ci-scope.txt and .github/workflows/mobile.yml.
#      Markdown and every other changed path are ignored.
#   2. A counted path can be scoped only when it is a file under apps/mobile/lib/features/<area>/, or a *_test.dart
#      under apps/mobile/test/ outside test/support/ and test/fixtures/. Any other counted path (shared app code,
#      l10n, assets, pubspec, test support, the contract client, these scripts, the workflow) can change every test,
#      so the answer is ALL.
#   3. The areas with a real API are the entries of tools/mobile-ci-scope.txt. The areas this change touches are the
#      first directory under lib/features/ of each changed feature file.
#   4. A test runs when it changed, when it imports no feature code (a shared test), when every feature it imports is
#      an area with a real API, or when it imports an area this change touches. Only import and export lines count.
#
# Written for bash 3.2.
set -euo pipefail
# A fixed locale gives the same sort order and character ranges on every machine.
export LC_ALL=C

repo="$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)"
scope_file="$repo/tools/mobile-ci-scope.txt"

# Answers ALL, with the reason on standard error, and stops.
run_all() {
  echo "scope: all tests ($1)" >&2
  echo ALL
  exit 0
}

if [ "${MOBILE_TEST_SCOPE:-all}" != "scoped" ]; then
  run_all "MOBILE_TEST_SCOPE is not scoped"
fi
if [ -z "${MOBILE_TEST_BASE:-}" ] && [ -z "${MOBILE_TEST_CHANGED:-}" ]; then
  run_all "scoped, but neither MOBILE_TEST_BASE nor MOBILE_TEST_CHANGED is set"
fi

# The changed paths, one per line, relative to the repository root. --no-renames lists both the old and the new path
# of a move, so a file that left a shared directory is seen.
if [ -n "${MOBILE_TEST_CHANGED:-}" ]; then
  changed="$MOBILE_TEST_CHANGED"
else
  case "$MOBILE_TEST_BASE" in
    -*) run_all "MOBILE_TEST_BASE starts with a dash" ;;
  esac
  command -v git >/dev/null 2>&1 || run_all "git is not installed"
  merge_base="$(git -C "$repo" merge-base "$MOBILE_TEST_BASE" HEAD)" || run_all "no merge base for $MOBILE_TEST_BASE and HEAD"
  tracked="$(git -C "$repo" diff --name-only --no-renames "$merge_base" --)" || run_all "git diff failed"
  # CI starts from a clean checkout, so an untracked file there was written by an earlier build step: it is not a change.
  untracked=""
  if [ -z "${GITHUB_ACTIONS:-}" ]; then
    untracked="$(git -C "$repo" ls-files --others --exclude-standard)" || run_all "git ls-files failed"
  fi
  changed="$tracked"$'\n'"$untracked"
fi

# Sort the counted paths: a scoped one adds an area or a test, any other one means ALL.
changed_tests=""
changed_areas=""
while IFS= read -r path; do
  path="${path#./}"
  [ -n "$path" ] || continue
  case "$path" in
    *.md) continue ;; # Documentation does not widen an otherwise scoped code change.
    '"'*)
      run_all "git quoted the path $path" ;;
    apps/mobile/lib/features/*/*)
      rest="${path#apps/mobile/lib/features/}"
      area="${rest%%/*}"
      case "$area" in
        *[!A-Za-z0-9_]*) run_all "the feature directory name $area has unexpected characters" ;;
      esac
      changed_areas="$changed_areas$area"$'\n' ;;
    apps/mobile/test/support/* | apps/mobile/test/fixtures/*)
      run_all "$path is shared test support" ;;
    apps/mobile/test/*_test.dart)
      changed_tests="$changed_tests${path#apps/mobile/}"$'\n' ;;
    apps/mobile/* | packages/contracts/clients/dart/* | tools/check-mobile.sh | tools/test-check-mobile.sh | tools/mobile-test-scope.sh \
      | tools/mobile-ci-scope.txt | .github/workflows/mobile.yml)
      run_all "$path can change every test" ;;
  esac
done <<EOF
$changed
EOF

# The areas: one path per line in the scope file. Comments and blank lines are skipped, anything odd means ALL.
[ -r "$scope_file" ] || run_all "tools/mobile-ci-scope.txt is missing"
scope_areas=""
scope_regex=""
while IFS= read -r line || [ -n "$line" ]; do
  line="${line%%#*}"
  line="${line#"${line%%[![:space:]]*}"}"
  line="${line%"${line##*[![:space:]]}"}"
  [ -n "$line" ] || continue
  case "$line" in
    *[!A-Za-z0-9_/]* | /* | */ | *//*)
      run_all "tools/mobile-ci-scope.txt has an entry that is not an area path: $line" ;;
  esac
  scope_areas="$scope_areas$line"$'\n'
  scope_regex="${scope_regex:+$scope_regex|}$line"
done < "$scope_file"
[ -n "$scope_areas" ] || run_all "tools/mobile-ci-scope.txt lists no areas"

# The areas this change touches, as one regex (a repeated area is skipped) and as a list for the summary.
changed_regex=""
changed_list=""
while IFS= read -r area; do
  [ -n "$area" ] || continue
  case " $changed_list " in *" $area "*) continue ;; esac
  changed_regex="${changed_regex:+$changed_regex|}$area"
  changed_list="${changed_list:+$changed_list }$area"
done <<EOF
$changed_areas
EOF

# The tests, as paths relative to apps/mobile.
cd "$repo/apps/mobile" || run_all "apps/mobile is missing"
all_tests="$(find test -type f -name '*_test.dart' | sort)" || run_all "the tests cannot be listed"
total="$(printf '%s\n' "$all_tests" | grep -c . || true)"
[ "$total" -gt 0 ] || run_all "no test files found"

changed_existing=""
while IFS= read -r file; do
  if [ -n "$file" ] && [ -f "$file" ]; then changed_existing="$changed_existing$file"$'\n'; fi
done <<EOF
$changed_tests
EOF
# The import lines say what a test is about. A test that imports an area without a real API is about that area, so it
# waits until a change touches the area. A test that imports no feature code is shared and always runs.
selected=""
while IFS= read -r file; do
  [ -n "$file" ] || continue
  imports="$(grep -E '^[[:space:]]*(import|export)[[:space:]].*features/' "$file" || true)"
  if [ -z "$imports" ]; then
    selected="$selected$file"$'\n'
    continue
  fi
  outside="$(grep -vE "features/($scope_regex)/" <<<"$imports" || true)"
  if [ -z "$outside" ]; then
    selected="$selected$file"$'\n'
  elif [ -n "$changed_regex" ] && grep -qE "features/($changed_regex)/" <<<"$imports"; then
    selected="$selected$file"$'\n'
  fi
done <<EOF
$all_tests
EOF

selected="$(printf '%s\n%s\n' "$changed_existing" "$selected" | grep -v '^$' | sort -u || true)"
[ -n "$selected" ] || run_all "no test was selected"

count="$(printf '%s\n' "$selected" | grep -c .)"
echo "scoped: $count of $total test files (areas this change touches: ${changed_list:-none})" >&2
printf '%s\n' "$selected"
