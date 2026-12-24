#!/usr/bin/env bash
# Prepare, start and inspect the opt-in local RTC service. The API remains on macOS.
# Runtime credentials live in ignored files and are never printed.
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
REPO="$(cd "$HERE/../.." && pwd)"
VOICE_VM="${VOICE_VM:-dilki-dev}"
VOICE_STATE="$REPO/.local/voice/runtime.json"

die() { echo "error: $*" >&2; exit 1; }
lan_ip() {
  if [ -n "${VOICE_MAC_LAN_IP:-}" ]; then
    printf '%s\n' "$VOICE_MAC_LAN_IP"
  else
    ipconfig getifaddr "${VOICE_WIFI_INTERFACE:-en0}"
  fi
}

case "${1:-}" in
  prepare)
    VOICE_ADDRESS="$(lan_ip)" || die "set VOICE_MAC_LAN_IP to the Mac's Wi-Fi IPv4 address"
    python3 - "$REPO" "$VOICE_ADDRESS" <<'PY'
import ipaddress
import json
import os
from pathlib import Path
import secrets
import sys

root, address = Path(sys.argv[1]), sys.argv[2]
ip = ipaddress.IPv4Address(address)
if ip.is_loopback or ip.is_unspecified or not ip.is_private:
    raise SystemExit('Use the Mac private LAN IPv4 address, not localhost or a public address')
state = root / '.local/voice/runtime.json'
state.parent.mkdir(mode=0o700, parents=True, exist_ok=True)
data = json.loads(state.read_text()) if state.exists() else {
    'apiKey': 'local-voice-key', 'apiSecret': secrets.token_hex(32),
}
data.update(lanIp=address, apiUrl='http://127.0.0.1:7880', publicUrl=f'ws://{address}:7880')
config = root / 'infra/stack/livekit/livekit.local.yaml'
template = (config.parent / 'livekit.local.yaml.example').read_text()
rendered = template.replace('REPLACE_WITH_MAC_LAN_IP', address).replace(
    'REPLACE_WITH_RANDOM_LOCAL_SECRET', data['apiSecret'])
for path, content in [(state, json.dumps(data, indent=2) + '\n'), (config, rendered)]:
    fd = os.open(path, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
    os.fchmod(fd, 0o600)
    with os.fdopen(fd, 'w') as output:
        output.write(content)
phone_env = root / '.local/voice/dev.json'
phone_defines = {'DILKI_FLAVOR': 'dev', 'DILKI_API_BASE_URL': f'http://{address}:8080/v1',
                 'DILKI_VOICE_CALLS': 'true'}
phone_env.write_text(json.dumps(phone_defines, indent=2) + '\n')
(state.parent / 'smoke-defines.json').write_text(json.dumps({
    **phone_defines, 'DILKI_RTC_SMOKE': 'true', 'DILKI_VOICE_SMOKE_URL': f'http://{address}:8091',
}, indent=2) + '\n')
print(f'Prepared private local RTC configuration for {address}')
PY
    ;;
  up)
    [ -f "$VOICE_STATE" ] || die "run infra/scripts/voice-local.sh prepare first"
    "$HERE/deploy.sh" "lima:$VOICE_VM" local
    limactl copy "$REPO/infra/stack/livekit/livekit.local.yaml" "$VOICE_VM:/opt/dilki/env/livekit.yaml"
    limactl shell "$VOICE_VM" -- chmod 600 /opt/dilki/env/livekit.yaml
    limactl shell "$VOICE_VM" -- /opt/dilki/compose/dc --profile voice up -d --force-recreate livekit
    ;;
  relay)
    command -v socat >/dev/null || die "install socat first: brew install socat"
    VOICE_ADDRESS="$(lan_ip)" || die "set VOICE_MAC_LAN_IP"
    echo "Forwarding local API on $VOICE_ADDRESS:8080; Ctrl-C stops this relay"
    exec socat "TCP-LISTEN:8080,bind=$VOICE_ADDRESS,reuseaddr,fork" TCP:127.0.0.1:8080
    ;;
  build-apk)
    VOICE_APK_FLAVOR="${VOICE_APK_FLAVOR:-dev}"
    case "$VOICE_APK_FLAVOR" in
      dev) VOICE_APK_DEFINES="$REPO/.local/voice/dev.json" ;;
      staging) VOICE_APK_DEFINES="$REPO/apps/mobile/env/staging.json" ;;
      *) die "VOICE_APK_FLAVOR must be dev or staging" ;;
    esac
    [ -f "$VOICE_APK_DEFINES" ] || die "missing $VOICE_APK_DEFINES; run prepare for local dev builds"
    python3 - "$VOICE_APK_DEFINES" "$VOICE_APK_FLAVOR" <<'PY'
import json
from pathlib import Path
import sys
from urllib.parse import urlsplit

defines = json.loads(Path(sys.argv[1]).read_text())
flavor = sys.argv[2]
if defines.get('DILKI_FLAVOR') != flavor:
    raise SystemExit('Build flavor must match the Dart defines')
if flavor == 'staging':
    url = urlsplit(defines.get('DILKI_API_BASE_URL', ''))
    if url.scheme != 'https' or url.netloc != 'api-stg.dilki.in' or url.path != '/v1' or url.query or url.fragment:
        raise SystemExit('Staging APK requires the KVM HTTPS API')
PY
    VOICE_APK_SYMBOLS="$REPO/.local/voice/symbols/profile"
    if [ "$VOICE_APK_FLAVOR" = staging ]; then
      VOICE_APK_SYMBOLS="$VOICE_APK_SYMBOLS/staging"
    fi
    mkdir -p "$REPO/.local/voice"
    (
      cd "$REPO/apps/mobile"
      # Gradle can retain an older merged libapp.so after Flutter updates its AOT output.
      # A published APK always starts clean; ordinary debug/hot-reload work may stay incremental.
      flutter clean
      flutter build apk --profile --flavor "$VOICE_APK_FLAVOR" \
        --dart-define-from-file="$VOICE_APK_DEFINES" \
        --split-per-abi --target-platform android-arm64 \
        --split-debug-info="$VOICE_APK_SYMBOLS"
    )
    VOICE_APK="$REPO/apps/mobile/build/app/outputs/flutter-apk/app-arm64-v8a-$VOICE_APK_FLAVOR-profile.apk"
    VOICE_APK_VARIANT="${VOICE_APK_FLAVOR}Profile"
    python3 "$REPO/tools/check-apk-size.py" "$VOICE_APK" --max-mb 50 \
      --dart-library "$REPO/apps/mobile/build/app/intermediates/flutter/$VOICE_APK_VARIANT/arm64-v8a/app.so"
    python3 - "$VOICE_APK" "$REPO/.local/voice/dilki-voice-$VOICE_APK_FLAVOR.apk" <<'PY'
import os
from pathlib import Path
import shutil
import sys

source, output = map(Path, sys.argv[1:])
temporary = output.with_suffix('.new')
shutil.copy2(source, temporary)
os.replace(temporary, output)
print(f'Published optimized local-test APK: {output}')
PY
    ;;
  apk)
    VOICE_APK_FLAVOR="${VOICE_APK_FLAVOR:-dev}"
    case "$VOICE_APK_FLAVOR" in
      dev|staging) ;;
      *) die "VOICE_APK_FLAVOR must be dev or staging" ;;
    esac
    VOICE_ADDRESS="$(lan_ip)" || die "set VOICE_MAC_LAN_IP"
    python3 - "$REPO" "$VOICE_ADDRESS" "$VOICE_APK_FLAVOR" <<'PY'
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
import ipaddress
import shutil
import sys

root, address, flavor = Path(sys.argv[1]), sys.argv[2], sys.argv[3]
ip = ipaddress.IPv4Address(address)
if not ip.is_private or ip.is_loopback or ip.is_unspecified:
    raise SystemExit('Use the Mac private LAN IPv4 address')
apk = root / f'.local/voice/dilki-voice-{flavor}.apk'
if not apk.is_file():
    raise SystemExit(f'Build the {flavor} app first: VOICE_APK_FLAVOR={flavor} infra/scripts/voice-local.sh build-apk')

class Download(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path != '/apk':
            self.send_error(404)
            return
        with apk.open('rb') as source:
            self.send_response(200)
            self.send_header('Content-Type', 'application/vnd.android.package-archive')
            self.send_header('Content-Length', str(apk.stat().st_size))
            self.send_header('Content-Disposition', f'attachment; filename="dilki-voice-{flavor}.apk"')
            self.send_header('Cache-Control', 'no-store')
            self.end_headers()
            try:
                shutil.copyfileobj(source, self.wfile)
            except (BrokenPipeError, ConnectionResetError):
                pass

    def log_message(self, *_args):
        pass

print(f'Normal app APK: http://{address}:8091/apk; Ctrl-C stops downloads', flush=True)
ThreadingHTTPServer((address, 8091), Download).serve_forever()
PY
    ;;
  status)
    limactl shell "$VOICE_VM" -- /opt/dilki/compose/dc --profile voice ps
    ;;
  down)
    limactl shell "$VOICE_VM" -- /opt/dilki/compose/dc --profile voice stop livekit
    ;;
  *) die "usage: infra/scripts/voice-local.sh prepare|up|relay|build-apk|apk|status|down" ;;
esac
