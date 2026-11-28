#!/usr/bin/env bash
# Everything CI runs for the Flutter app, in the same order. Run it from anywhere, or with `make mobile-check`.
#
#   1. pub get, failing if pubspec.lock would change (the lock file is committed and must match pubspec.yaml)
#   2. the localization output is current: regenerating it changes nothing
#   3. fast localization and privacy contract tests
#   4. flutter analyze
#   5. the content gate (no visible text or data in lib/ outside the ARB files)
#   6. the tests. The parity tests skip themselves when there are no reference images, so this does not need the
#      design set or Chrome (apps/mobile/test/parity/README.md). The default is the full suite, so `make mobile-check`
#      is unchanged locally. On pull requests the workflow sets MOBILE_TEST_SCOPE=scoped, and then only the tests for
#      the features with a real backend API and the features the change touches run (tools/mobile-test-scope.sh).
#      CI runs --checks-only first, then --tests-only with MOBILE_TEST_SHARDS and MOBILE_TEST_SHARD_INDEX.
#      Tests stop on the first failure. Failed suites are never automatically rerun.
#
# Written for bash 3.2.
set -euo pipefail
tools_dir="$(cd "$(dirname "$0")" && pwd)"
cd "$(dirname "$0")/../apps/mobile"

step() { printf '\n==> %s\n' "$*"; }

phase="${1:-all}"
case "$phase" in
  all | --checks-only | --tests-only) ;;
  *) echo "Usage: $0 [--checks-only|--tests-only]" >&2; exit 2 ;;
esac
[ "$#" -le 1 ] || { echo "Too many arguments" >&2; exit 2; }

shard_flags=()
if [ -n "${MOBILE_TEST_SHARDS:-}${MOBILE_TEST_SHARD_INDEX:-}" ]; then
  case "${MOBILE_TEST_SHARDS:-}" in
    '' | *[!0-9]*) echo "MOBILE_TEST_SHARDS must be a positive integer" >&2; exit 2 ;;
  esac
  case "${MOBILE_TEST_SHARD_INDEX:-}" in
    '' | *[!0-9]*) echo "MOBILE_TEST_SHARD_INDEX must be a nonnegative integer" >&2; exit 2 ;;
  esac
  if [ "$MOBILE_TEST_SHARDS" -le 0 ] || [ "$MOBILE_TEST_SHARD_INDEX" -ge "$MOBILE_TEST_SHARDS" ]; then
    echo "Shard index must be below the positive shard count" >&2
    exit 2
  fi
  shard_flags=(--total-shards "$MOBILE_TEST_SHARDS" --shard-index "$MOBILE_TEST_SHARD_INDEX")
fi

command -v flutter >/dev/null 2>&1 || { echo "FAIL  flutter is not installed (see apps/mobile/README.md)" >&2; exit 1; }

step "pub get, lock file enforced"
flutter pub get --enforce-lockfile

if [ "$phase" != "--tests-only" ]; then
  step "localization output is current"
  before="$(cat lib/l10n/app_localizations*.dart | cksum)"
  flutter gen-l10n
  after="$(cat lib/l10n/app_localizations*.dart | cksum)"
  if [ "$before" != "$after" ]; then
    echo "FAIL  lib/l10n/app_localizations*.dart was out of date. It is regenerated now: commit the change." >&2
    exit 1
  fi

  # Catch missing translations and privacy regressions before analysis and the larger suite.
  step "localization and privacy contracts"
  flutter test --no-pub --fail-fast test/unit/language_test.dart test/unit/verification_privacy_test.dart

  step "analyze"
  flutter analyze --no-pub

  step "content gate"
  dart run tool/content_gate.dart
fi

if [ "$phase" = "--checks-only" ]; then
  echo "mobile checks: ok"
  exit 0
fi

step "tests"
# tools/mobile-test-scope.sh answers ALL (the full suite) unless MOBILE_TEST_SCOPE=scoped, and whenever it is unsure.
# Otherwise it lists the test files to run, relative to apps/mobile, and its summary goes to standard error.
selection="$("$tools_dir/mobile-test-scope.sh")" || selection=ALL
tests=()
if [ "$selection" != "ALL" ]; then
  while IFS= read -r file; do
    if [ -n "$file" ]; then tests+=("$file"); fi
  done <<EOF
$selection
EOF
fi
flutter test --no-pub --fail-fast ${shard_flags[@]+"${shard_flags[@]}"} ${tests[@]+"${tests[@]}"}

echo
echo "mobile: ok"
