#!/usr/bin/env python3
"""Export the design set's illustrations as Flutter image assets.

The artwork (logo mark, hero illustrations) is drawn by the design generator in
`design/design/_gen`. This tool calls the same generator
functions, so the assets are the exact art of the frames, then:

  1. renders each piece on a transparent 390x844 canvas (frame coordinates) at 1x, 2x, 3x
     and 4x with tool/design/render_frames.mjs (headless Chrome, --transparent), the same
     renderer that makes the parity reference images, so art pixels match the frames,
  2. finds its pixel bounds on the 4x render (integer 1x px, plus a 1 px margin),
  3. crops every scale to those bounds (rendering a small window directly is not reliable:
     Chrome clips windows under about 150 px tall),
  4. writes lib/shared/art/art_assets.g.dart with each asset's size and its offset
     from the anchor point the screens use.

Requirements: Python 3.12+ (the generator uses 3.12 f-strings), Pillow, Node 18+,
Google Chrome. Run from apps/mobile:

    python3.12 tool/design/export_art.py            # all pieces
    python3.12 tool/design/export_art.py logo_mark  # one piece
    python3.12 tool/design/export_art.py --manifest-only  # retain bounds, refresh paths

The verification hero and radar base use lossless WebP at every scale. Manifest-only refreshes
the registry from its existing bounds without requiring the design generator.

Nothing is written inside the design repo (no bytecode either).
"""
from __future__ import annotations

import os
import subprocess
import sys
import tempfile
from dataclasses import dataclass
from pathlib import Path
from typing import Callable

sys.dont_write_bytecode = True

MOBILE = Path(__file__).resolve().parents[2]
REPO = MOBILE.parents[1]
GEN = REPO / 'design/design/_gen'
IMG = REPO / 'design/img'
RENDER = MOBILE / 'tool/design/render_frames.mjs'
ASSETS = MOBILE / 'assets/art'
DART_OUT = MOBILE / 'lib/shared/art/art_assets.g.dart'
SCALES = (1, 2, 3, 4)
LOSSLESS_WEBP = {'hero_verify', 'radar_base', 'radar_orbit'}
MANIFEST_ONLY = sys.argv[1:] == ['--manifest-only']

if sys.version_info < (3, 12):
    sys.exit('export_art.py needs Python 3.12+ (the design generator uses 3.12 f-strings)')
if not MANIFEST_ONLY and not GEN.is_dir():
    sys.exit(f'design generator not found: {GEN}')
if not MANIFEST_ONLY:
    try:
        from PIL import Image
    except ImportError:
        sys.exit('Pillow is required: python3.12 -m pip install pillow')

    sys.path.insert(0, str(GEN))
    import lib  # noqa: E402  (design generator)
    import illus  # noqa: E402


@dataclass(frozen=True)
class Art:
    """One art asset. `draw` returns SVG markup in frame coordinates; (ax, ay) is the anchor the
    screen positions the art by (for heroes: centre x 195 and the hero box top)."""
    name: str
    dart: str
    draw: Callable[[], str]
    ax: float
    ay: float
    note: str


def _radar_base():
    """15 Matching Radar: halo, rings and the white disc of `call_halo` without the photo
    (the user's photo comes from the API) and without the orbit dots."""
    import re
    import lib2
    svg = lib2.call_halo(195, 340, 52, 'boy', lib.BTINT, dots=False)
    return re.sub(r'<clipPath id="ch\d+">.*', '', svg, flags=re.S).replace(f'<circle cx="195" cy="340" r="52" fill="{lib.BTINT}"/>', '')


def _radar_orbit():
    """15 Matching Radar: the orbit layer that turns (dots, Coral ring, decorative portraits)."""
    import math
    import lib2
    full = lib2.call_halo(195, 340, 52, 'boy', lib.BTINT, dots=True)
    dots = ''.join(m for m in full.split('\n') if 'opacity="0.55"' in m)
    import re
    dots = ''.join(re.findall(r'<circle[^>]*opacity="0.55"/>', full))
    o = [dots, f'<circle cx="195" cy="340" r="150" fill="none" stroke="{lib.CORAL}" stroke-opacity="0.18" stroke-width="1.5"/>']
    for ang, rr, bg in [(-40, 110, lib.CTINT), (150, 110, lib.CSURF), (60, 150, lib.BTINT), (230, 150, lib.CTINT)]:
        a = math.radians(ang)
        px, py = 195 + rr * math.cos(a), 340 + rr * math.sin(a)
        o.append(f'<circle cx="{px:.1f}" cy="{py:.1f}" r="24" fill="{lib.WHITE}" filter="url(#sh-card)"/>' + illus.portrait(px, py, 21, 'girl', bg))
    return ''.join(o)


ART = [
    Art('logo_mark', 'logoMark', lambda: illus.logo_mark(195, 282, 168, sparks_on=True), 195, 282,
        'Logo mark (LOGO3), 168 wide (01 Splash). Anchor: the mark centre.'),
    Art('hero_phone_call', 'heroPhoneCall', lambda: illus.hero_phone_call(119), 195, 119,
        'Tilted phone with a call icon (02 Phone Input). Anchor: centre x, top of the 164 px hero box.'),
    Art('hero_phone_otp', 'heroPhoneOtp', lambda: illus.hero_phone_otp(115), 195, 115,
        'Phone with a code bubble (03 SMS OTP). Anchor: centre x, top of the 164 px hero box.'),
    Art('hero_gender', 'heroGender', lambda: illus.hero_gender(115), 195, 115,
        'Two characters (04 Gender). Anchor: centre x, the y passed to hero_gender (hero box top + 12).'),
    Art('hero_girl_clean', 'heroGirlClean', lambda: illus.hero_girl_clean(111), 195, 111,
        'Character (05 Role Select). Anchor: centre x, the y passed to hero_girl_clean (hero box top + 8).'),
    Art('hero_permissions', 'heroPermissions', lambda: illus.hero_permissions(83), 195, 83,
        'Camera, microphone and bell (12 Permissions Primer). Anchor: centre x, the y passed to hero_permissions.'),
    Art('hero_shield', 'heroShield', lambda: illus.hero_shield(87), 195, 87,
        '18+ shield (06.1 Under-18 Blocked). Anchor: centre x, the y passed to hero_shield.'),
    Art('hero_calendar', 'heroCalendar',
        lambda: _without(illus.hero_calendar(71), lib.t1(195, 71 + 78 + 28, '12', 34, 700, lib.NAVY, 'middle')), 195, 71,
        'Calendar without its day count (03A Account Restore): the screen draws the days left from the API, '
        '34/700 Navy, centred on x 195, baseline y + 106. Anchor: centre x, the y passed to hero_calendar.'),
    Art('hero_verify', 'heroVerify', lambda: illus.hero_verify(111), 195, 111,
        'Girl holding a phone with a face-scan bubble (07). Anchor: centre x, the y passed to hero_verify.'),
    Art('hero_clock', 'heroClock', lambda: illus.hero_clock(150), 195, 150,
        'Clock (10 Verification Pending, 13 Guest banner). Anchor: centre x, the y passed to hero_clock.'),
    Art('hero_approved', 'heroApproved', lambda: illus.hero_approved(150), 195, 150,
        'Girl, confetti and check badge (11 Approved). Anchor: centre x, the y passed to hero_approved.'),
    Art('hero_rejected', 'heroRejected', lambda: illus.hero_rejected(150), 195, 150,
        'Rejected illustration (11 B and C). Anchor: centre x, the y passed to hero_rejected.'),
    Art('hero_languages', 'heroLanguages', lambda: illus.hero_languages(150), 195, 150,
        'Speech bubbles (09A). Anchor: centre x, the y passed to hero_languages.'),
    Art('hero_guidelines', 'heroGuidelines', lambda: illus.hero_guidelines(150), 195, 150,
        'Guidelines illustration (11A). Anchor: centre x, the y passed to hero_guidelines.'),
    Art('radar_base', 'radarBase', _radar_base, 195, 340,
        'Halo, rings and white disc of 15 Matching Radar (the photo is drawn by the app). Anchor: circle centre.'),
    Art('radar_orbit', 'radarOrbit', _radar_orbit, 195, 340,
        'Turning orbit layer of 15 (dots, Coral ring, decorative portraits). Anchor: circle centre.'),
    Art('face_girl', 'faceGirl', lambda: lib.face_circle('girl', lib.CTINT)(167, 394), 195, 422,
        'Girl portrait in a 56 px Coral Tint circle (04 Female card, every state). Anchor: the circle centre.'),
    Art('face_boy', 'faceBoy', lambda: lib.face_circle('boy', lib.BTINT)(167, 394), 195, 422,
        'Boy portrait in a 56 px Blue Tint circle (04 Male card). Anchor: the circle centre.'),
    Art('face_boy_selected', 'faceBoySelected',
        lambda: lib.face_circle('boy', lib.BTINT)(167, 394).replace(f'fill="{lib.BTINT}"', f'fill="{lib.WHITE}"', 1),
        195, 422, 'Boy portrait on a White circle (04 Male card, selected). Anchor: the circle centre.'),
]


def _without(svg: str, part: str) -> str:
    """`svg` without one drawn element: data the screen draws itself (a day count)."""
    if part not in svg:
        sys.exit('export_art: the element to remove is not in the art any more; the generator changed')
    return svg.replace(part, '', 1)


def svg_doc(body: str, vb: tuple[int, int, int, int]) -> str:
    x, y, w, h = vb
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="{x} {y} {w} {h}" '
            f'font-family="{lib.FONT}">\n{lib.defs_block()}\n{body}\n</svg>\n')


def render(design_dir: Path, out: Path, scale: int) -> None:
    out.mkdir(parents=True, exist_ok=True)
    cmd = ['node', str(RENDER), '--design-dir', str(design_dir), '--out', str(out), '--img-dir', str(IMG),
           '--scale', str(scale), '--transparent', '--force', '--quiet', '--jobs', '4']
    r = subprocess.run(cmd, capture_output=True, text=True)
    if r.returncode != 0:
        sys.exit(f'render failed (scale {scale}):\n{r.stdout}\n{r.stderr}')


def main(names: list[str]) -> None:
    selected = [a for a in ART if not names or a.name in names]
    unknown = set(names) - {a.name for a in ART}
    if unknown:
        sys.exit(f'unknown art name(s): {", ".join(sorted(unknown))}')

    with tempfile.TemporaryDirectory(prefix='dilki-art-') as tmp:
        tmp = Path(tmp)
        # 1. full-canvas renders at every scale
        full = tmp / 'full' / 'art'
        full.mkdir(parents=True)
        for a in selected:
            (full / f'{a.name}.svg').write_text(svg_doc(a.draw(), (0, 0, 390, 844)), encoding='utf-8')
        for s in SCALES:
            render(tmp / 'full', tmp / f'png{s}', s)

        # 2. bounds from the 4x render
        regions = {}
        for a in selected:
            im = Image.open(tmp / 'png4' / f'{a.name}.png')
            if im.mode != 'RGBA':
                sys.exit(f'{a.name}: expected an RGBA render, got {im.mode} (is --transparent supported?)')
            bbox = im.getchannel('A').getbbox()
            if bbox is None:
                sys.exit(f'{a.name}: nothing was drawn')
            x0, y0 = bbox[0] // 4 - 1, bbox[1] // 4 - 1
            x1, y1 = -(-bbox[2] // 4) + 1, -(-bbox[3] // 4) + 1
            x0, y0, x1, y1 = max(x0, 0), max(y0, 0), min(x1, 390), min(y1, 844)
            regions[a.name] = (x0, y0, x1 - x0, y1 - y0)
            if x0 == 0 or y0 == 0 or x1 == 390 or y1 == 844:
                print(f'warning: {a.name} touches the canvas edge; it may be clipped', file=sys.stderr)

        # 3. crop every scale to the bounds
        for s in SCALES:
            dest = ASSETS if s == 1 else ASSETS / f'{s}.0x'
            dest.mkdir(parents=True, exist_ok=True)
            for a in selected:
                x, y, w, h = regions[a.name]
                im = Image.open(tmp / f'png{s}' / f'{a.name}.png')
                if im.size != (390 * s, 844 * s):
                    sys.exit(f'{a.name}@{s}x canvas is {im.size}, expected {(390 * s, 844 * s)}')
                cropped = im.crop((x * s, y * s, (x + w) * s, (y + h) * s))
                if a.name in LOSSLESS_WEBP:
                    cropped.save(dest / f'{a.name}.webp', lossless=True, quality=100, method=6, exact=True)
                else:
                    cropped.save(dest / f'{a.name}.png', optimize=True)

    write_dart(regions)
    for a in selected:
        x, y, w, h = regions[a.name]
        print(f'{a.name:18s} region x={x} y={y} {w}x{h}  offset from anchor ({x - a.ax:g}, {y - a.ay:g})')


def write_dart(new_regions: dict[str, tuple[int, int, int, int]]) -> None:
    """Rewrites the manifest for every piece whose PNG exists (keeps pieces not re-exported)."""
    known = {}
    if DART_OUT.exists():
        import re
        for m in re.finditer(r"'assets/art/(\w+)\.(?:png|webp)', dx: (-?[\d.]+), dy: (-?[\d.]+), width: (\d+), height: (\d+)",
                             DART_OUT.read_text(encoding='utf-8')):
            n, dx, dy, w, h = m.groups()
            a = next((a for a in ART if a.name == n), None)
            if a:
                known[n] = (round(float(dx) + a.ax), round(float(dy) + a.ay), int(w), int(h))
    known.update(new_regions)
    lines = [
        '// GENERATED by tool/design/export_art.py from the design generator. Do not edit.',
        '// Each asset is the frame art trimmed to its pixel bounds; dx/dy place its top-left',
        '// relative to the anchor point named in the comment (logical px, 390-wide frame).',
        '',
        "import 'art_spec.dart';",
        '',
        'abstract final class ArtAssets {',
    ]
    for a in ART:
        if a.name not in known:
            continue
        x, y, w, h = known[a.name]
        dx, dy = x - a.ax, y - a.ay
        lines.append(f'  /// {a.note}')
        extension = 'webp' if a.name in LOSSLESS_WEBP else 'png'
        lines.append(f"  static const {a.dart} = ArtSpec('assets/art/{a.name}.{extension}', dx: {dx:g}, dy: {dy:g}, "
                     f'width: {w}, height: {h});')
        lines.append('')
    if lines[-1] == '':
        lines.pop()
    lines.append('}')
    DART_OUT.parent.mkdir(parents=True, exist_ok=True)
    DART_OUT.write_text('\n'.join(lines) + '\n', encoding='utf-8')


if __name__ == '__main__':
    if MANIFEST_ONLY:
        write_dart({})
    else:
        main(sys.argv[1:])
