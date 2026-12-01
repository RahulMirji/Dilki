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
| Reviewed foreground call-recovery fixes, clean ARM64 profile | **47.53 MB** | 47,528,433 bytes; passes the 50 MB budget; 45.33 MiB |
| Development Android FCM integration, clean ARM64 profile | **48.29 MB** | 48,292,420 bytes; passes the 50 MB budget; Firebase Messaging included |
| Development Android PiP and call service enabled, clean ARM64 profile | **48.30 MB** | 48,300,403 bytes; passes the 50 MB budget; no additional SDK or ABI |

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

## Reviewed foreground calling UI artifact

The reviewed calling APK is 47,528,433 bytes (47.53 MB), profile ARM64, package `in.dilki.mobile.dev`, version code 2001. Its SHA-256 is `ff1702c665a73f78c2de88c89d33a3b89911a0138fafb26ea21bb211ebf547ca`. Fresh AOT build ID `fa292fd0299f9b1c22eabed62729785f` matches the packaged library after stripping. This candidate fixes camera-upgrade retries, dial/video attempt ownership and foreground cleanup recovery, without adding an SDK, native architecture, bundled imagery or dependency. It was built from the reviewed PR checkout; matching external symbols remain outside the APK. The foreground calling runbook records verification and remaining device acceptance. Native picture-in-picture and background call processing remain deferred; the minimize button currently displays an explicit coming-soon message.


## Previous local Android FCM candidate

The 1 December 2026 local candidate is **48,292,420 bytes (48.29 MB)**, profile ARM64, package `in.dilki.mobile.dev`, version code 2001. SHA-256: `388a3411ca8b29c0ef67aab4d6e4632c5909dcdc07f46f03af25fc0f75bc5fda`. Fresh AOT build ID `fa292fd019fc68ee22eabed65348e856` matches the packaged Dart library. The required build helper passed the 50,000,000-byte gate before publishing, and the final installed emulator APK matches this hash. App data and the existing caller session were retained.

This build adds Firebase Messaging and development incoming-call notifications. The existing active-call foreground service remains separately gated and disabled in the local defines. Native PiP and background host availability remain pending. See the [Android Firebase handoff](android-firebase-setup.md) for sender setup, verification and physical-host acceptance. No two-way background audio or actual host-device FCM receipt is claimed by this size measurement.


## Previous local Android PiP candidate

The enabled development PiP/background-call candidate is **48,300,403 bytes (48.30 MB)**, profile ARM64, package `in.dilki.mobile.dev`, version code 2001. SHA-256: `17404bc30b707e52e5b03c4a2069a0a5fb3ca93bf0146bbea5e6bb621493c152`. Fresh AOT build ID `fa292fd0bb82bd2222eabed6b9a23b45` matches the packaged Dart library. The required build helper passed before publishing. PiP reuses the existing activity, room and tracks; no new media SDK or ABI was added.

The ignored local defines now enable `DILKI_BACKGROUND_CALLS` for the pending phone acceptance, while the ordinary feature default and production admission guards remain unchanged. Ninety focused calling tests and eleven native tests passed. Actual two-phone background audio, PiP video, lock-screen behavior and audio routing still require the host phone. See the [floating-call handoff](android-floating-calls.md).

## Previous incoming-call and screen-lock candidate

The 1 December 2026 profile ARM64 APK is **48,310,823 bytes (48.31 MB)**, package `in.dilki.mobile.dev`, version code 2001. SHA-256: `2f67b048fb4c2d110ad77e9e2f78c253a605ba69452b86fc0ff9c79311ab35cb`. Fresh AOT build ID `fa292fd0730f6bbd22eabed6551db678` matches the packaged library. The required helper passed the size/freshness gates before publishing; the download and installed emulator APK match this hash. Update installation preserved app data and the caller session.

This adds native Android call-style alerts and lightweight Flutter incoming-call motion without another SDK, bundled image or ABI. Notification denial no longer rejects the active-call foreground service. 159 affected Flutter tests and 15 native tests passed. The isolated PR checkout also passes the full mobile gate: 1,376 tests, with 440 missing-reference parity checks skipped. The 18 preserved profile-test analysis issues remain only in the original workspace; those unrelated edits are excluded from the PR. Physical screen-lock audio and two-phone media acceptance remain pending. See the [floating-call handoff](android-floating-calls.md) and [incoming presentation update](android-firebase-setup.md#incoming-presentation-update-1-december-2026).

## Current PR #39 review-fix candidate

The profile ARM64 APK is **48,314,487 bytes (48.31 MB)**, package `in.dilki.mobile.dev`, version code 2001. SHA-256: `66f1843297e0feab54083b5a2be160cc385d8174f340922735885f3f3a5b5134`. Fresh AOT build ID `fa292fd0a43d170822eabed648df43d6` matches the packaged library. The required size/freshness gates passed before publishing. No extra SDK, ABI or bundled image was added.

The isolated full mobile gate passes 1,388 tests (440 missing-reference parity checks skipped); backend tests pass 181 and native JVM tests pass 18. The original 12 unrelated edits remain excluded. The [review decisions](android-calling-review.md) distinguish ten fixed defects from the deliberate foreground Decline behavior. Physical-device calling acceptance remains pending.
