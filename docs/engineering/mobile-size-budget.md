# Android download size budget

## What the budget measures

The direct-download ARM64 Android test APK must be at most **50,000,000 bytes (50 decimal MB)**. Aim for 40 MB as features grow. This is an APK file/download budget, not the app's installed storage, user data, cache or total device storage usage. MiB and MB are different units; the check uses decimal MB explicitly.

Debug builds are development tools and are excluded from this distribution budget. The [Flutter size guide](https://docs.flutter.dev/perf/app-size) explains why hot reload/debugging overhead makes debug size unrepresentative of a production download.

For Google Play, upload a properly signed release Android App Bundle and measure the actual device-specific download. The AAB's upload file size is not the end user's download size. Play can omit other CPU architectures and density/language splits. See [Android's size guidance](https://developer.android.com/topic/performance/reduce-apk-size). No production release or Play download measurement is claimed until signing and a real release build are configured.

## Measurements on 30 November 2026

| Artifact | Actual APK file size | Interpretation |
|---|---:|---|
| Previous normal-app debug APK | 210.75 MB | Contains hot-reload kernel, debug engine/validation code, additional native architectures and incremental packaging overhead |
| Initial single-ABI profile APK | 74.13 MB | AOT code and ARM64 only, before manual-download native compression |
| Profile APK with compressed native libraries | 50.48 MB | Just above the strict 50 MB gate, before asset conversion |
| Initial clean ARM64 profile APK with lossless WebP | **47.48 MB** | 47,481,169 bytes; passes the 50 MB budget; 45.28 MiB |
| Call UI redesign, clean ARM64 profile APK | **47.45 MB** | 47,451,389 bytes; passes the 50 MB budget; 45.25 MiB |
| Live-video APK before the updated control trays | **47.49 MB** | 47,491,509 bytes; passes the 50 MB budget; 45.29 MiB |
| Calling UI with clear video header and larger ended identity, clean ARM64 profile | **47.52 MB** | 47,523,409 bytes; passes the 50 MB budget; 45.32 MiB |
| Current reviewed call-recovery fixes, clean ARM64 profile | **47.53 MB** | 47,528,433 bytes; passes the 50 MB budget; 45.33 MiB |

The initial debug APK included a 43.03 MB compressed Dart kernel, a 37.58 MB ARM64 debug Flutter engine, a 15.24 MB validation layer, and about 22.93 MB of other-architecture WebRTC/native libraries. The archive also contained a roughly 43 MB unused gap left by incremental packaging. A clean package prevents that stale container overhead from being distributed.

The two positioning examples originally occupied 4,138,537 bytes as PNGs. Lossless WebP occupies 2,509,660 bytes, saving 1,628,877 bytes. Dimensions and decoded RGBA pixels were compared and were identical. No language fonts, call functionality or screens were removed.

The final APK is about 77.5% smaller than the previous debug download. It was installed over the existing emulator app without clearing account data, and the normal authenticated Home screen opened. The extracted native-library directory contains Flutter, WebRTC and `liblivekit_ffi.so`. The 64 targeted positioning/layout tests and the content gate passed. Two-device speech has not been repeated on this exact optimized artifact; the host was offline during the post-install check. Retest real calling and camera verification on the physical phone before treating this artifact as accepted for distribution.

## Repeatable local build

From the repository root:

```sh
# Prepare local API/RTC addresses once or after a LAN IP change.
infra/scripts/voice-local.sh prepare

# Build the normal app, enforce the size gate, and atomically replace the downloadable APK.
infra/scripts/voice-local.sh build-apk

# Serve the fixed artifact to the physical phone on the same Wi-Fi.
infra/scripts/voice-local.sh apk
```

The build helper uses:

```sh
# apps/mobile
flutter build apk --profile --flavor dev \
  --dart-define-from-file=../../.local/voice/dev.json \
  --split-per-abi --target-platform android-arm64 \
  --split-debug-info=../../.local/voice/symbols/profile
```

Profile builds use ahead-of-time compilation and omit the debug hot-reload kernel. They are optimized local QA builds, not production release certification. Only ARM64 native libraries are delivered in this APK; other CPU architectures require their own build. Preserve the matching external symbol files for diagnosing a distributed build.

The `profile` variant compresses native `.so` files for manual download. Android extracts these at installation, so installed storage is larger than the APK and includes an additional native-library copy. This is a deliberate QA transfer-size tradeoff; release/app-bundle packaging retains its defaults. See the [Android packaging API](https://developer.android.com/reference/tools/gradle-api/8.3/com/android/build/api/variant/JniLibsApkPackaging) and [installed-storage caveat](https://developer.android.com/guide/practices/page-sizes).

Check any candidate APK separately:

```sh
python3 tools/check-apk-size.py .local/voice/dilki-voice-dev.apk --max-mb 50
```

The helper cleans Flutter/Gradle output before publishing builds, then also compares the packaged Dart library GNU build ID with the fresh Flutter AOT `app.so`. This catches stale merged native libraries that can otherwise produce a successful build containing old screens. The check rejected the previous installed APK and accepted the current clean artifact. The helper publishes only after both freshness and size checks pass. Oversized builds leave the previous downloadable artifact intact. If incremental packaging leaves unexpected dead space, run `flutter clean` from `apps/mobile` and rebuild. Do not manually rezip or modify a signed APK.

Per-ABI Flutter APKs use ABI-specific version codes. This ARM64 QA APK has version code 2001, while an earlier universal debug build had code 1. Android will reject an ordinary downgrade back to that older version code. Keep using the QA helper for manual updates; developers switching back to debug must handle the version-code transition deliberately without clearing user data unnecessarily.

## Production follow-up

- Configure the upload key through the existing `android/key.properties` workflow. Keep the current release-key requirement; do not replace it with a debug-signing fallback.
- Build a signed release AAB with Flutter/Android's existing release shrinking and tree shaking. Run `--analyze-size` on a dedicated measurement build, or use `--split-debug-info` for the distribution build; the pinned Flutter CLI does not permit both flags together.
- Verify a representative ARM64 Play download stays below 50 MB. Add a corresponding CI budget when the signed release pipeline exists. The local APK check does not certify every Play device configuration.
- Review actual packaged bytes after adding SDKs, languages, images or video. Prefer lossless compression first. Keep streamed tutorial/user media remote and cache it deliberately rather than bundling it into the base app.
- Retest startup, authentication, camera/video verification and real audio calling after changing build optimization, native packaging or assets.

## Current calling UI artifact

The reviewed calling APK is 47,528,433 bytes (47.53 MB), profile ARM64, package `in.dilki.mobile.dev`, version code 2001. Its SHA-256 is `ff1702c665a73f78c2de88c89d33a3b89911a0138fafb26ea21bb211ebf547ca`. Fresh AOT build ID `fa292fd0299f9b1c22eabed62729785f` matches the packaged library after stripping. This candidate fixes camera-upgrade retries, dial/video attempt ownership and foreground cleanup recovery, without adding an SDK, native architecture, bundled imagery or dependency. It was built from the reviewed PR checkout; matching external symbols remain outside the APK. The foreground calling runbook records verification and remaining device acceptance. Native picture-in-picture and background call processing remain deferred; the minimize button currently displays an explicit coming-soon message.
