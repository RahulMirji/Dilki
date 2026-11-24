#!/usr/bin/env bash
# Shows which tools this repository's commands need and which of them you have. `make doctor`.
# The exit code is 1 only when a tool that `make check` needs is missing.
# Written for bash 3.2.
set -euo pipefail
cd "$(dirname "$0")/.."

missing=0

# row <group> <tool> <needed for make check: yes|no> <install hint> [version arguments...]
row() {
  local group="$1" tool="$2" need="$3" hint="$4" ver
  shift 4
  if command -v "$tool" >/dev/null 2>&1; then
    ver="$("$tool" "$@" 2>&1 | grep -m 1 '[0-9]' || true)"
    printf '  %-8s %-11s ok        %s\n' "$group" "$tool" "$ver"
  else
    printf '  %-8s %-11s MISSING   %s\n' "$group" "$tool" "$hint"
    if [ "$need" = yes ]; then missing=1; fi
  fi
}

echo "Tools"
row core   git        yes "install the Xcode command line tools: xcode-select --install" --version
row core   make       yes "install the Xcode command line tools: xcode-select --install" --version
row check  shellcheck yes "brew install shellcheck" --version
row check  lychee     yes "brew install lychee" --version
row check  actionlint yes "brew install actionlint" --version
row check  gitleaks   yes "brew install gitleaks" version
row check  docker     no  "optional: make check-compose is skipped without it" --version
row app    flutter    no  "see apps/mobile/README.md; the version is pinned in apps/mobile/.fvmrc" --version
row app    node       no  "needed by the design tools and the mock API (18 or later)" --version
row vm     limactl    no  "brew install lima; see docs/infra/01-local-vm.md" --version
row other  gh         no  "optional: brew install gh" --version

echo
echo "Pins"

# The Flutter version the app pins, against the one installed.
pinned="$(sed -n 's/.*"flutter"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' apps/mobile/.fvmrc 2>/dev/null | head -n 1 || true)"
if command -v flutter >/dev/null 2>&1 && [ -n "$pinned" ]; then
  have="$(flutter --version 2>/dev/null | sed -n '1s/^Flutter \([0-9][0-9.]*\).*/\1/p' || true)"
  if [ "$have" = "$pinned" ]; then
    printf '  %-26s ok        %s\n' "Flutter" "$have"
  else
    printf '  %-26s DIFFERENT %s installed, the app pins %s\n' "Flutter" "${have:-unknown}" "$pinned"
  fi
fi

# The design set is a submodule and is only needed by the design tools.
if [ -d design/design ]; then
  printf '  %-26s ok        %s\n' "design set (design/)" "fetched"
else
  printf '  %-26s not fetched   git submodule update --init design\n' "design set (design/)"
fi

echo
if [ "$missing" -eq 0 ]; then
  echo "Everything that make check needs is installed."
else
  echo "Something that make check needs is missing. Install it with the hint above."
fi
exit "$missing"
