# Verification audio fixture

`verification-tone.amr` contains a generated 440 Hz tone: 750 AMR-NB frames,
15 seconds, 8 kHz, mono, 12.2 kbit/s. It contains no speech or personal data.

The normalization test copies this audio into its generated video, then checks
real AMR-to-AAC conversion. Ubuntu's standard FFmpeg includes AMR decoding but
not the optional `libopencore_amrnb` encoder, so fixture generation is separate
from test execution.

Regenerate with an FFmpeg build containing that encoder:

```sh
ffmpeg -nostdin -hide_banner -loglevel error -y \
  -f lavfi -i sine=frequency=440:sample_rate=8000 \
  -frames:a 750 -c:a libopencore_amrnb -b:a 12200 -ac 1 \
  -f amr apps/backend/test/fixtures/verification-tone.amr
python3 - <<'PY'
from pathlib import Path
p = Path('apps/backend/test/fixtures/verification-tone.amr')
data = p.read_bytes()
assert data.startswith(b'#!AMR\n') and len(data) >= 6 + 750 * 32
assert all(((data[6 + i * 32] >> 3) & 15) == 7 for i in range(750))
p.write_bytes(data[:6 + 750 * 32])
PY
```

The final step removes encoder flush padding and retains exactly 750 complete
12.2 kbit/s frames.
