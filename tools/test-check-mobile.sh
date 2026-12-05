#!/usr/bin/env bash
# Exercise the mobile CI runner without downloading Flutter or running the app suite.
# Written for bash 3.2.
set -euo pipefail
tools_dir="$(cd "$(dirname "$0")" && pwd)"
temporary="$(mktemp -d "${TMPDIR:-/tmp}/dilki-mobile-runner.XXXXXX")"
trap 'rm -rf "$temporary"' EXIT
mkdir -p "$temporary/tools" "$temporary/apps/mobile/lib/l10n" "$temporary/bin"
cp "$tools_dir/check-mobile.sh" "$temporary/tools/check-mobile.sh"
printf 'generated localization\n' > "$temporary/apps/mobile/lib/l10n/app_localizations.dart"
cat > "$temporary/tools/mobile-test-scope.sh" <<'SH'
#!/usr/bin/env bash
printf '%s\n' "${TEST_SELECTION:-ALL}"
SH
cat > "$temporary/bin/flutter" <<'SH'
#!/usr/bin/env bash
set -euo pipefail
invocation="${0##*/} $*"
printf '%s\n' "$invocation" >> "$RUNNER_LOG"
if [ -n "${FAIL_COMMAND:-}" ] && [[ "$invocation" == "$FAIL_COMMAND"* ]]; then
  exit 1
fi
SH
cp "$temporary/bin/flutter" "$temporary/bin/dart"
chmod +x "$temporary/tools/"*.sh "$temporary/bin/"*
export PATH="$temporary/bin:$PATH"
export RUNNER_LOG="$temporary/commands.log"
runner="$temporary/tools/check-mobile.sh"

run() {
  : > "$RUNNER_LOG"
  "$runner" "$@" > "$temporary/output.log" 2>&1
}
expect_line() {
  if ! grep -Fxq -- "$1" "$RUNNER_LOG"; then
    echo "Missing invocation: $1" >&2
    cat "$RUNNER_LOG" >&2
    exit 1
  fi
}
expect_count() {
  local count
  count="$(grep -c -- "$1" "$RUNNER_LOG" || true)"
  [ "$count" -eq "$2" ] || { echo "Expected $2 calls matching $1, got $count" >&2; exit 1; }
}

run --checks-only
expect_line 'flutter pub get --enforce-lockfile'
expect_line 'flutter gen-l10n'
expect_line 'flutter test --no-pub --fail-fast test/unit/language_test.dart test/unit/verification_privacy_test.dart'
expect_line 'flutter analyze --no-pub'
expect_line 'dart run tool/content_gate.dart'
expect_count '^flutter test' 1

export MOBILE_TEST_SHARDS=4 MOBILE_TEST_SHARD_INDEX=2
export TEST_SELECTION=$'test/unit/first_test.dart\ntest/unit/second_test.dart'
run --tests-only
expect_line 'flutter test --no-pub --fail-fast --total-shards 4 --shard-index 2 test/unit/first_test.dart test/unit/second_test.dart'
expect_count '^flutter gen-l10n' 0
expect_count '^flutter analyze' 0
unset MOBILE_TEST_SHARDS MOBILE_TEST_SHARD_INDEX TEST_SELECTION

run
expect_count '^flutter test' 2
expect_line 'flutter test --no-pub --fail-fast'

export FAIL_COMMAND='flutter test'
if run --checks-only; then
  echo 'Failed contract checks must fail validation' >&2
  exit 1
fi
expect_count '^flutter test' 1
expect_count '^flutter analyze' 0

# Even an old environment setting must not repeat a failed suite.
export MOBILE_TEST_RETRIES=3
if run --tests-only; then
  echo 'A failed suite must fail the shard' >&2
  exit 1
fi
expect_count '^flutter test' 1
unset FAIL_COMMAND MOBILE_TEST_RETRIES

export MOBILE_TEST_SHARDS=4 MOBILE_TEST_SHARD_INDEX=4
if run --tests-only; then
  echo 'An out-of-range shard must fail before running Flutter' >&2
  exit 1
fi
expect_count '^flutter' 0
unset MOBILE_TEST_SHARDS MOBILE_TEST_SHARD_INDEX

if run --unknown; then
  echo 'An unknown phase must fail' >&2
  exit 1
fi
expect_count '^flutter' 0
echo 'mobile runner: ok'

# A README next to a feature change must not widen its selected tests to the whole suite.
scope_repo="$temporary/scope"
mkdir -p "$scope_repo/tools" "$scope_repo/apps/mobile/test/unit"
cp "$tools_dir/mobile-test-scope.sh" "$scope_repo/tools/"
# Keep the documentation-scope fixture independent of the growing production API list.
printf 'auth\n' > "$scope_repo/tools/mobile-ci-scope.txt"
printf "import 'package:dilki_mobile/features/auth/auth.dart';\n" > "$scope_repo/apps/mobile/test/unit/auth_test.dart"
printf "import 'package:dilki_mobile/features/chat/chat.dart';\n" > "$scope_repo/apps/mobile/test/unit/chat_test.dart"
printf "import 'package:dilki_mobile/features/payouts/payouts.dart';\n" > "$scope_repo/apps/mobile/test/unit/payouts_test.dart"
selection="$(MOBILE_TEST_SCOPE=scoped MOBILE_TEST_CHANGED=$'apps/mobile/README.md\napps/mobile/lib/features/chat/chat.dart' "$scope_repo/tools/mobile-test-scope.sh")"
expected=$'test/unit/auth_test.dart\ntest/unit/chat_test.dart'
[ "$selection" = "$expected" ] || { echo "Markdown widened feature scope: $selection" >&2; exit 1; }
selection="$(MOBILE_TEST_SCOPE=scoped MOBILE_TEST_CHANGED=$'packages/contracts/clients/dart/README.md\napps/mobile/lib/features/chat/chat.dart' "$scope_repo/tools/mobile-test-scope.sh")"
[ "$selection" = "$expected" ] || { echo "Contract documentation widened feature scope: $selection" >&2; exit 1; }
selection="$(MOBILE_TEST_SCOPE=scoped MOBILE_TEST_CHANGED=apps/mobile/lib/shared/widget.dart "$scope_repo/tools/mobile-test-scope.sh")"
[ "$selection" = ALL ] || { echo 'Shared code must still select the full suite' >&2; exit 1; }
echo 'mobile documentation scope: ok'
