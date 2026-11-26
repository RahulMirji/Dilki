#!/usr/bin/env bash
# Everything CI runs for the Flutter app, in the same order. Run it from anywhere, or with `make mobile-check`.
#
#   1. pub get, failing if pubspec.lock would change (the lock file is committed and must match pubspec.yaml)
#   2. the localization output is current: regenerating it changes nothing
#   3. flutter analyze
#   4. the content gate (no visible text or data in lib/ outside the ARB files)
#   5. the tests. The parity tests skip themselves when there are no reference images, so this does not need the
#      design set or Chrome (apps/mobile/test/parity/README.md). The default is the full suite, so `make mobile-check`
#      is unchanged locally. On pull requests the workflow sets MOBILE_TEST_SCOPE=scoped, and then only the tests for
#      the features with a real backend API and the features the change touches run (tools/mobile-test-scope.sh).
#      MOBILE_TEST_RETRIES=N reruns a failed run up to N times, announced as a warning (see the comment at that
#      step). The default is 0.
#
# Written for bash 3.2.
set -euo pipefail
tools_dir="$(cd "$(dirname "$0")" && pwd)"
cd "$(dirname "$0")/../apps/mobile"

step() { printf '\n==> %s\n' "$*"; }

command -v flutter >/dev/null 2>&1 || { echo "FAIL  flutter is not installed (see apps/mobile/README.md)" >&2; exit 1; }

step "pub get, lock file enforced"
flutter pub get --enforce-lockfile

step "localization output is current"
before="$(cat lib/l10n/app_localizations*.dart | cksum)"
flutter gen-l10n
after="$(cat lib/l10n/app_localizations*.dart | cksum)"
if [ "$before" != "$after" ]; then
  echo "FAIL  lib/l10n/app_localizations*.dart was out of date. It is regenerated now: commit the change." >&2
  exit 1
fi

step "analyze"
flutter analyze --no-pub

step "content gate"
dart run tool/content_gate.dart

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
# Known flake: test/unit/chat_socket_test.dart, "a socket closed before auth.ok refreshes the token and backs off",
# counts reconnect attempts in a fixed 900 ms window against a random backoff, and fails about 1 run in 10 on
# unchanged code. The workflow sets MOBILE_TEST_RETRIES so one flake does not fail an unrelated pull request. Locally
# the default is 0: you see every failure. A rerun is announced, never hidden. When the test is fixed, drop the
# variable from .github/workflows/mobile.yml.
retries="${MOBILE_TEST_RETRIES:-0}"
attempt=0
while :; do
  if flutter test --no-pub ${tests[@]+"${tests[@]}"}; then
    if [ "$attempt" -gt 0 ]; then
      msg="the tests passed only on rerun $attempt of $retries: at least one test is flaky (see tools/check-mobile.sh)"
      echo "WARNING  $msg"
      if [ -n "${GITHUB_ACTIONS:-}" ]; then echo "::warning title=Flaky test::$msg"; fi
    fi
    break
  fi
  if [ "$attempt" -ge "$retries" ]; then
    echo "FAIL  the tests failed" >&2
    exit 1
  fi
  attempt=$((attempt + 1))
  echo "The tests failed. Running them again ($attempt of $retries) in case a flaky test was the cause."
done

echo
echo "mobile: ok"
