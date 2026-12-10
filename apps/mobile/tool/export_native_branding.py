#!/usr/bin/env python3
"""Export native launcher/launch assets from the approved Dilki mark.

Requires Pillow. Run from anywhere with Python 3.12+; --check verifies committed
exports without changing them. No app SDK or signing material is involved.
"""
from __future__ import annotations

import io
import json
import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont, ImageOps

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / 'assets/logo/dilki-mark-v2.png'
RES = ROOT / 'android/app/src/main/res'
IOS = ROOT / 'ios/Runner/Assets.xcassets'
CREAM = '#FFF4D6'
NAVY = '#10233F'
CHECK = sys.argv[1:] == ['--check']
if sys.argv[1:] not in ([], ['--check']):
    raise SystemExit('Usage: export_native_branding.py [--check]')

original = Image.open(SOURCE).convert('RGBA')
# Tiny low-alpha extraction remnants must not determine an icon's safe-area scale.
# This changes only the export bounds; colors/alpha inside the logo are retained.
bounds = original.getchannel('A').point(lambda alpha: 255 if alpha > 32 else 0).getbbox()
assert bounds is not None
mark = original.crop(bounds)
outputs: dict[Path, bytes] = {}


def png(path: Path, image: Image.Image) -> None:
    data = io.BytesIO()
    image.save(data, format='PNG', optimize=True)
    outputs[path] = data.getvalue()


def webp(path: Path, image: Image.Image) -> None:
    data = io.BytesIO()
    image.save(data, format='WEBP', lossless=True, method=6, exact=True)
    encoded = data.getvalue()
    decoded = Image.open(io.BytesIO(encoded)).convert('RGBA')
    assert decoded.size == image.size and decoded.tobytes() == image.convert('RGBA').tobytes()
    outputs[path] = encoded


def centered(size: int, width: int, *, background=None, safe_radius=None) -> Image.Image:
    logo = ImageOps.contain(mark, (width, width), Image.Resampling.LANCZOS)
    while True:
        canvas = Image.new('RGBA', (size, size))
        canvas.alpha_composite(logo, ((size - logo.width) // 2, (size - logo.height) // 2))
        if safe_radius is None:
            break
        alpha = canvas.getchannel('A')
        center = (size - 1) / 2
        inside = all(
            math.hypot(x - center, y - center) <= safe_radius
            for y in range(size) for x in range(size) if alpha.getpixel((x, y)) > 32
        )
        if inside:
            break
        logo = logo.resize((int(logo.width * 0.95), int(logo.height * 0.95)), Image.Resampling.LANCZOS)
    if background:
        canvas = Image.alpha_composite(Image.new('RGBA', (size, size), background), canvas).convert('RGB')
    return canvas


def lockup(scale: int) -> Image.Image:
    image = Image.new('RGBA', (192 * scale, 192 * scale))
    logo = ImageOps.contain(mark, (168 * scale, 124 * scale), Image.Resampling.LANCZOS)
    image.alpha_composite(logo, ((image.width - logo.width) // 2, 8 * scale))
    font = ImageFont.truetype(str(ROOT / 'assets/fonts/PlusJakartaSans-Bold.ttf'), 36 * scale)
    draw = ImageDraw.Draw(image)
    draw.text((image.width / 2, 142 * scale), 'Dilki', font=font, fill=NAVY, anchor='mt')
    return image


for density, size in [('mdpi', 48), ('hdpi', 72), ('xhdpi', 96), ('xxhdpi', 144), ('xxxhdpi', 192)]:
    png(RES / f'mipmap-{density}/ic_launcher.png', centered(size, round(size * 0.76), background=CREAM))

# Android adaptive layers are 108 dp; keep the visible mark within the 66 dp circle.
webp(RES / 'drawable-xxxhdpi/dilki_launcher_foreground.webp', centered(432, 232, safe_radius=132))
# Android 12+ without an icon background: 288 dp canvas, 192 dp safe circle.
webp(RES / 'drawable-xxxhdpi/dilki_splash_icon.webp', centered(1152, 672, safe_radius=384))
webp(RES / 'drawable-xxxhdpi/dilki_launch_logo.webp', lockup(4))

for item in json.loads((IOS / 'AppIcon.appiconset/Contents.json').read_text())['images']:
    size = round(float(item['size'].split('x')[0]) * float(item['scale'].removesuffix('x')))
    png(IOS / 'AppIcon.appiconset' / item['filename'], centered(size, round(size * 0.76), background=CREAM))
for scale in (1, 2, 3):
    suffix = '' if scale == 1 else f'@{scale}x'
    png(IOS / f'LaunchImage.imageset/LaunchImage{suffix}.png', lockup(scale))

# Flutter uses the same mark once the first app frame replaces the native launch window.
runtime = ImageOps.contain(mark, (504, 384), Image.Resampling.LANCZOS)
webp(ROOT / 'assets/art/dilki-brand-mark-v2.webp', runtime)

for path, data in outputs.items():
    if CHECK:
        if not path.exists() or path.read_bytes() != data:
            raise SystemExit(f'Stale branding export: {path.relative_to(ROOT)}')
    else:
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(data)
print(f'Native branding: {len(outputs)} exports {"verified" if CHECK else "written"}; mask-safe alpha bounds checked.')
