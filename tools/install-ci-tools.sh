#!/usr/bin/env bash
# Installs pinned copies of the tools that the CI checks need, on Linux (x86_64 or arm64). Every download is checked
# against a SHA-256 written here, so a changed or tampered release fails the install instead of running.
#
#   tools/install-ci-tools.sh lychee shellcheck            to $HOME/.local/bin
#   tools/install-ci-tools.sh --dir /usr/local/bin gitleaks
#
# Tools: lychee, actionlint, gitleaks, shellcheck. The versions are the ones the checks were written against.
# When GITHUB_PATH is set (GitHub Actions), the install directory is added to it, so later steps find the tools.
# On macOS use Homebrew: brew install shellcheck lychee actionlint gitleaks.
#
# To change a version: download the new release, compute the SHA-256 yourself, and for lychee, actionlint and
# gitleaks compare it with the checksum the project publishes. Update the version, URL and hash together.
# ShellCheck publishes no checksum, so its hash is the value seen on first download over TLS.
set -euo pipefail

die() { echo "error: $*" >&2; exit 1; }

[ "$(uname -s)" = Linux ] || die "this installer is for Linux. On macOS: brew install shellcheck lychee actionlint gitleaks"
case "$(uname -m)" in
  x86_64|amd64) arch=x86_64 ;;
  aarch64|arm64) arch=arm64 ;;
  *) die "unsupported CPU: $(uname -m)" ;;
esac

dir="$HOME/.local/bin"
tools=()
while [ $# -gt 0 ]; do
  case "$1" in
    --dir) [ $# -ge 2 ] || die "--dir needs a directory"; dir="$2"; shift 2 ;;
    -h|--help) sed -n '2,14p' "$0"; exit 0 ;;
    -*) die "unknown option: $1" ;;
    *) tools+=("$1"); shift ;;
  esac
done
[ ${#tools[@]} -gt 0 ] || die "name at least one tool: lychee, actionlint, gitleaks, shellcheck"

command -v curl >/dev/null || die "curl is required"
command -v sha256sum >/dev/null || die "sha256sum is required"

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$dir"

# install <name> <url> <sha256> <path of the program inside the archive>
install_one() {
  local name="$1" url="$2" sha="$3" member="$4"
  echo "==> $name"
  curl -fsSL --retry 3 --retry-delay 2 -o "$tmp/pkg" "$url"
  echo "$sha  $tmp/pkg" | sha256sum -c - >/dev/null || die "$name: the download does not match its pinned SHA-256 ($url)"
  tar -xf "$tmp/pkg" -C "$tmp" "$member"
  install -m 0755 "$tmp/$member" "$dir/$name"
  rm -rf "${tmp:?}/pkg" "${tmp:?}/${member%%/*}"
}

for tool in "${tools[@]}"; do
  case "$tool:$arch" in
    lychee:x86_64)
      install_one lychee https://github.com/lycheeverse/lychee/releases/download/lychee-v0.24.2/lychee-x86_64-unknown-linux-gnu.tar.gz \
        1f4e0ef7f6554a6ed33dd7ac144fb2e1bbed98598e7af973042fc5cd43951c9a lychee-x86_64-unknown-linux-gnu/lychee ;;
    lychee:arm64)
      install_one lychee https://github.com/lycheeverse/lychee/releases/download/lychee-v0.24.2/lychee-aarch64-unknown-linux-gnu.tar.gz \
        91a7bd65685da41b90ccb9bc867a3d649a7818042dae04ff405e55a25bddee4c lychee-aarch64-unknown-linux-gnu/lychee ;;
    actionlint:x86_64)
      install_one actionlint https://github.com/rhysd/actionlint/releases/download/v1.7.12/actionlint_1.7.12_linux_amd64.tar.gz \
        8aca8db96f1b94770f1b0d72b6dddcb1ebb8123cb3712530b08cc387b349a3d8 actionlint ;;
    actionlint:arm64)
      install_one actionlint https://github.com/rhysd/actionlint/releases/download/v1.7.12/actionlint_1.7.12_linux_arm64.tar.gz \
        325e971b6ba9bfa504672e29be93c24981eeb1c07576d730e9f7c8805afff0c6 actionlint ;;
    gitleaks:x86_64)
      install_one gitleaks https://github.com/gitleaks/gitleaks/releases/download/v8.30.1/gitleaks_8.30.1_linux_x64.tar.gz \
        551f6fc83ea457d62a0d98237cbad105af8d557003051f41f3e7ca7b3f2470eb gitleaks ;;
    gitleaks:arm64)
      install_one gitleaks https://github.com/gitleaks/gitleaks/releases/download/v8.30.1/gitleaks_8.30.1_linux_arm64.tar.gz \
        e4a487ee7ccd7d3a7f7ec08657610aa3606637dab924210b3aee62570fb4b080 gitleaks ;;
    shellcheck:x86_64)
      install_one shellcheck https://github.com/koalaman/shellcheck/releases/download/v0.11.0/shellcheck-v0.11.0.linux.x86_64.tar.xz \
        8c3be12b05d5c177a04c29e3c78ce89ac86f1595681cab149b65b97c4e227198 shellcheck-v0.11.0/shellcheck ;;
    shellcheck:arm64)
      install_one shellcheck https://github.com/koalaman/shellcheck/releases/download/v0.11.0/shellcheck-v0.11.0.linux.aarch64.tar.xz \
        12b331c1d2db6b9eb13cfca64306b1b157a86eb69db83023e261eaa7e7c14588 shellcheck-v0.11.0/shellcheck ;;
    *) die "unknown tool: $tool (choose from lychee, actionlint, gitleaks, shellcheck)" ;;
  esac
done

if [ -n "${GITHUB_PATH:-}" ]; then echo "$dir" >> "$GITHUB_PATH"; fi
echo "installed to $dir:"
for tool in "${tools[@]}"; do
  case "$tool" in
    gitleaks) echo "  gitleaks $("$dir/gitleaks" version)" ;;
    shellcheck) echo "  shellcheck $("$dir/shellcheck" --version | sed -n 2p)" ;;
    *) echo "  $("$dir/$tool" --version | head -n 1)" ;;
  esac
done
