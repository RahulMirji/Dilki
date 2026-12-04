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

## Text-chat candidate — 4 December 2026

The clean development profile ARM64 APK containing durable text chat and the final inbox/request redesign is **48,453,609 bytes (48.453609 decimal MB)**. The required build helper verified its packaged Dart build ID against fresh AOT output and published `.local/voice/dilki-voice-dev.apk`. The independent 50,000,000-byte check passed. The normal application ID is `in.dilki.mobile.dev`, version code 2001; existing release signing guards are unchanged.

The reviewed build removes the reception toggle, keeps requests enabled by default, enlarges request avatars and uses a red Decline pill. It also includes the final draft/send recovery and clock-safe native chat notification fixes, replacing the earlier 48,435,653-byte artifact that predated draft-save hardening. The emulator received an update install with its original data and account session retained. Its installed base APK and the fixed LAN download have the same SHA-256 as the delivered artifact. The APK contains only `arm64-v8a` native libraries, including LiveKit. Physical two-phone chat/FCM acceptance and an iPhone runtime check remain pending. This measurement does not claim a production release or repeat two-way calling acceptance. See the [text-chat handoff](text-chat.md).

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

## 1 December 2026 background availability and host history candidate

The local QA APK is **48,327,423 bytes (48.33 MB)**, profile ARM64, package `in.dilki.mobile.dev`, version code 2001. SHA-256: `f9fbc607aa9c21c173a00ca9c6fa3d16f72437a8e17ee342315634fdc30d389d`. Fresh AOT build ID `fa292fd05f4864a022eabed6ca8e5e60` matches the packaged Dart library. The required build helper passed the 50,000,000-byte gate. Download and installed emulator APK match this hash.

This build adds a 30-minute, permission-gated Android background host availability session and persisted host call history/statistics. The live local API and worker use migration `202612010002_background_availability_history`. Backend tests pass 193; mobile tests pass 1,403, with 440 missing-reference parity checks skipped. The final history-layout adjustment passes 126 focused host-ops tests. Two-phone physical acceptance remains with the tester. See [background availability and host history](background-availability-history.md).

## 1 December 2026 availability badge-removal candidate

The local QA APK is **48,327,319 bytes (48.33 MB)**, profile ARM64, package `in.dilki.mobile.dev`, version code 2001. SHA-256: `657ebb8e265eb989feb706fcbeeb29d77e7b5a91c8fce0e0b7c0c9b66969de84`. Fresh AOT build ID `fa292fd0005a4cdf22eabed66f4a891a` passed the required helper's freshness and 50,000,000-byte gates. The `/apk` download matches this file. It removes only the host-dashboard availability-expiry banner; the USB-connected phone was not updated.

Physical logcat confirms FCM delivery followed by a fatal `IllegalArgumentException` while posting `Notification.CallStyle`: the notification has neither a foreground-service flag nor a full-screen intent. The same failure occurred on voice and video invitations. The call-push delivery rows report `ACCEPTED_BY_FCM`. See Android's [API 33 notification-service check](https://android.googlesource.com/platform/frameworks/base/%2B/android-13.0.0_r83/services/core/java/com/android/server/notification/NotificationManagerService.java) and the [call notification guidance](https://developer.android.com/develop/ui/compose/notifications/call-style). The fix follows below.

## 1 December 2026 FCM call-alert fix candidate

The local QA APK is **48,327,891 bytes (48.33 MB)**, profile ARM64, package `in.dilki.mobile.dev`, version code 2001. SHA-256: `a6bfaee804e272a282d138caf55936a031e9fabd18772dc1792e57688d7958e7`. Fresh AOT build ID `fa292fd0005a4cdf22eabed66f4a891a` passed the required helper's freshness and 50,000,000-byte gates. The `/apk` download and USB-connected host installation match this hash.

Incoming `CallStyle` alerts now include a full-screen intent when Android grants access. If access is unavailable or the platform rejects the style, the client posts a high-priority call notification with Answer/Decline actions instead. The existing onboarding already asks for notifications, microphone and camera before hosting. The host app updated without clearing its session and opened successfully. Two-device voice/video acceptance remains pending.

## 1 December 2026 custom incoming heads-up candidate

The local QA APK is **48,332,629 bytes (48.33 MB)**, profile ARM64, package `in.dilki.mobile.dev`, version code 2001. SHA-256: `df21495e79b26cb2511661ae5e821ba40baace4f58fa8d7d8b454f34d1ebab07`. Fresh AOT build ID `fa292fd0005a4cdf22eabed66f4a891a` passed the required helper's freshness and 50,000,000-byte gates.

API 24+ incoming call heads-up alerts use a native custom `RemoteViews` card. It retains the CallStyle metadata, full-screen intent and existing Answer/Decline pending intents. The card shows a generated initials avatar because the FCM payload does not contain a caller photo and uploaded avatars require authenticated access. APK build and size checks passed, and the served `/apk` download matches this hash; physical FCM presentation and action acceptance remain pending.

## 1 December 2026 incoming-call screen refresh candidate

The profile ARM64 APK is **48,330,369 bytes (48.33 MB)**, package `in.dilki.mobile.dev`, version code 2001. SHA-256: `9ce97bbd3db4ebdcbca7885b83421a9599cbb131ef66a4c209e6362c9b135006`. Fresh AOT build ID `fa292fd0c68a781022eabed61bde0073` matches the packaged Dart library. The required helper passed freshness and 50,000,000-byte size gates. The served `/apk` download and USB-installed base APK match this hash. The update retained the existing app install and data. Incoming-call visual acceptance remains with the device tester.


## Quick Match and recovery build, 3 December 2026

The clean profile ARM64 APK measures **48,382,585 bytes (48.38 MB)**, below the 50,000,000-byte limit. Package `in.dilki.mobile.dev`, version `1.0.0`, code `2001`; SHA-256 `18584d659f1df97fe73fb905b4d2f18a8346d8b96bb085dc560340459cca2b15`. The required build helper verified fresh AOT build ID `fa292fd0b6cc710622eabed6674961b9` before publishing `.local/voice/dilki-voice-dev.apk`.

An update install succeeded on the USB-connected itel S667LN (Android 13) and ARM64 Android 17 emulator. Both installed base APK hashes match the published artifact. Existing app-data inodes and first-install times remained unchanged. Both app processes launched without observed startup exceptions. The emulator retained its signed-in user Home session. The phone initially showed OTP verification and, at the final check, was signed in to a host account with availability online. No call was active before installation. Physical two-device Quick Match audio/video acceptance remains pending; installation is not proof of media acceptance.
