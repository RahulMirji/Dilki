#!/usr/bin/env python3
"""Check an APK's actual file size against the manual-download budget (decimal MB)."""

import argparse
from collections import defaultdict
from pathlib import Path
import struct
import zipfile


def dart_build_id(data: bytes) -> bytes:
    """Read the GNU build ID preserved when Android strips an ARM64 Dart library."""
    if data[:6] != b"\x7fELF\x02\x01":
        raise ValueError("expected a little-endian ELF64 Dart library")
    offset = struct.unpack_from("<Q", data, 32)[0]
    stride, count = struct.unpack_from("<HH", data, 54)
    for index in range(count):
        header = offset + index * stride
        if struct.unpack_from("<I", data, header)[0] != 4:  # PT_NOTE
            continue
        cursor = struct.unpack_from("<Q", data, header + 8)[0]
        end = cursor + struct.unpack_from("<Q", data, header + 32)[0]
        while cursor + 12 <= end:
            name_size, value_size, kind = struct.unpack_from("<III", data, cursor)
            cursor += 12
            name = data[cursor:cursor + name_size].rstrip(b"\0")
            cursor += (name_size + 3) & ~3
            value = data[cursor:cursor + value_size]
            cursor += (value_size + 3) & ~3
            if name == b"GNU" and kind == 3 and value:
                return value
    raise ValueError("Dart library has no GNU build ID")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("apk", type=Path)
    parser.add_argument("--max-mb", type=int, default=50)
    parser.add_argument("--dart-library", type=Path,
                        help="fresh Flutter app.so; reject stale native merge output before publishing")
    args = parser.parse_args()
    if args.max_mb <= 0:
        parser.error("--max-mb must be positive")
    if not args.apk.is_file() or args.apk.suffix.lower() != ".apk":
        parser.error("provide an existing APK file")
    try:
        with zipfile.ZipFile(args.apk) as archive:
            entries = archive.infolist()
            if args.dart_library:
                try:
                    fresh = dart_build_id(args.dart_library.read_bytes())
                    packaged = dart_build_id(archive.read("lib/arm64-v8a/libapp.so"))
                except (OSError, KeyError, ValueError, struct.error) as error:
                    parser.error(f"could not verify Dart build identity: {error}")
                if fresh != packaged:
                    print("FAIL: APK contains stale Dart code; clean Flutter/Gradle output and rebuild")
                    return 1
                print(f"PASS: packaged Dart build matches fresh AOT output ({fresh.hex()})")
    except zipfile.BadZipFile:
        parser.error("the artifact is not a readable APK ZIP archive")

    size = args.apk.stat().st_size
    limit = args.max_mb * 1_000_000
    architectures = sorted({
        entry.filename.split("/")[1]
        for entry in entries
        if entry.filename.startswith("lib/") and len(entry.filename.split("/")) >= 3
    })
    result = "PASS" if size <= limit else "FAIL"
    print(f"{result}: {args.apk.name}: {size / 1_000_000:.2f} MB / {args.max_mb} MB")
    print("Native architectures: " + ", ".join(architectures))
    if size > limit:
        groups: dict[str, int] = defaultdict(int)
        for entry in entries:
            groups["/".join(entry.filename.split("/")[:2])] += entry.compress_size
        print("Largest packaged groups (compressed bytes, decimal MB):")
        for name, count in sorted(groups.items(), key=lambda pair: pair[1], reverse=True)[:6]:
            print(f"  {count / 1_000_000:6.2f} MB  {name}")
        print("Measure an optimized single-ABI APK; debug/universal builds have separate overhead.")
    return 0 if size <= limit else 1


if __name__ == "__main__":
    raise SystemExit(main())
