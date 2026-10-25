#!/usr/bin/env python3
"""Measure how far a region of the Flutter render is shifted from the design reference.

For each region (logical px) it searches integer shifts of the actual render (in device px,
default +-6) and reports the shift with the smallest mean difference, and the mean
difference before and after. A large improvement means a positional offset to fix; a small
one means the region differs in shape (rasterization, real flags, design placeholders).

    python3.12 tool/design/region_offsets.py 02_Phone-Input_Empty 24,441,342,56 0,303,390,80

Reads build/parity/{expected,actual}. Needs Pillow.
"""
import sys

from PIL import Image, ImageChops, ImageStat

SCALE = 3


def mean_diff(a, b):
    return sum(ImageStat.Stat(ImageChops.difference(a, b)).mean) / 3


def main(frame, regions, search=6):
    e = Image.open(f'build/parity/expected/{frame}.png').convert('RGB')
    a = Image.open(f'build/parity/actual/{frame}.png').convert('RGB')
    for spec in regions:
        x, y, w, h = (float(v) for v in spec.split(','))
        box = tuple(int(round(v * SCALE)) for v in (x, y, x + w, y + h))
        ref = e.crop(box)
        base = mean_diff(ref, a.crop(box))
        best = (base, 0, 0)
        for dy in range(-search, search + 1):
            for dx in range(-search, search + 1):
                d = mean_diff(ref, a.crop((box[0] + dx, box[1] + dy, box[2] + dx, box[3] + dy)))
                if d < best[0] - 1e-9:
                    best = (d, dx, dy)
        print(f'{spec:>22}  mean {base:6.2f} -> {best[0]:6.2f}  at shift dx={best[1] / SCALE:+.2f} dy={best[2] / SCALE:+.2f} (logical px)')


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2:])
