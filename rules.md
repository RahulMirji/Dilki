# Mobile build and delivery rules for all coding agents

These rules apply to every LLM or coding agent that changes, builds, installs, or shares a new version of the Dilki app. Read this file at the start of that work. The project owner requires an APK around **40–50 MB**, with a hard maximum of **50,000,000 bytes** for the shared ARM64 Android APK. Smaller is acceptable; never add padding to reach 40 MB.

## Required build path

From the repository root, use:

```sh
infra/scripts/voice-local.sh build-apk
```

This cleans generated Flutter/Gradle output, builds the normal app as an ARM64 profile APK with external symbol output, checks its actual file size, and atomically publishes `.local/voice/dilki-voice-dev.apk`. The existing local defines must match the intended API and feature flags. Run `infra/scripts/voice-local.sh prepare` only when initial setup or the LAN address requires it; do not overwrite unrelated local configuration.

For local manual downloads, use `infra/scripts/voice-local.sh apk`. The fixed download route is `/apk` on the Mac's LAN port 8091. The API relay and local services must also be running for phone API/call testing.

Debug builds are allowed for interactive development, hot reload, and focused debugging. They must not replace the shared size-controlled APK or be presented as the final distributable. Production builds require the existing upload-key workflow and a signed release app bundle; a local profile APK is not production release certification.

## Mandatory size gate

Before sharing or installing a candidate as the new deliverable, run:

```sh
python3 tools/check-apk-size.py .local/voice/dilki-voice-dev.apk --max-mb 50
```

- Check the exact artifact that will be delivered, not an older APK or a different ABI/build mode. The build helper also requires the packaged Dart library build ID to match fresh AOT output; never bypass this freshness gate.
- Report actual bytes or decimal MB. Distinguish APK download size from installed storage and cache; distinguish MB from MiB.
- If the check fails, reduce the size and rebuild. Do not raise the threshold, disable the check, silently substitute another artifact, or claim completion with an oversized APK.
- Keep the previous published APK intact until its replacement passes. Do not manually modify or rezip an APK after signing.
- Use CPU-specific builds for manual delivery. Do not ship extra native architectures in one APK unnecessarily.
- Keep matching symbol files outside the APK for debugging. Do not commit private signing material, RTC credentials, account tokens, or local environment files.
- Native-library compression in the QA profile reduces transfer size by extracting libraries during installation. Do not claim the installed app will occupy only the APK's size.

The current pipeline targets ARM64 devices. Other architectures need a separately built and measured artifact. For Google Play, measure the actual device-specific download from the signed AAB; do not compare only the upload file's size to this APK budget.

## Preserve behavior and visual quality

- Do not remove calling, required native libraries, supported languages, screens, or permissions merely to meet the budget without an explicit product decision.
- Prefer measured build optimizations and lossless asset compression. After lossless conversion, compare decoded pixels/dimensions and update asset references, content-gate expectations, and documentation together.
- Keep release signing guards intact. Do not switch production releases to debug signing as a shortcut.
- Run checks appropriate to the change. After native packaging or dependency changes, check installation/startup and native library availability; test affected camera/audio behavior before claiming it is verified.
- If a check cannot be completed, state the exact limitation. Never report two-way audio as proven from a published microphone track alone.

## Install and prove the correct version

- Use the actual APK returned by the successful build; verify its application ID, ABI, version code, and size.
- For the normal local app, install/update `in.dilki.mobile.dev`. The separate `in.dilki.mobile.dev.rtccheck` probe is not the product app.
- Preserve app data and sessions. Use an update install; do not uninstall or clear storage to fix a stale-screen report without the owner's explicit instruction.
- Check for an active call before replacing the running app. Do not interrupt a user's live test unnecessarily.
- After installation, verify the running package and compare the installed base APK's SHA-256 with the delivered artifact when investigating stale code. Force-stop/relaunch the normal app when a clean process start is required; this does not require clearing its data.
- Account for ABI-specific version codes. The current ARM64 QA build uses code 2001; older universal debug builds used code 1. Avoid accidental downgrades or a data-destructive reinstall.
- Check real backend responses and account eligibility. An unchanged design does not prove old code is installed.

## Calling test state

Foreground local audio/video calling is non-billable and server-allowlisted. Both the normal user and host must be eligible test accounts. A newly created local account may require an explicit allowlist update; do not silently enable this mode in production.

The host must be signed in on its own device, have the selected Voice/Video channel enabled, tap Go Online, and maintain a valid device-owned presence lease while foreground. Offline/busy hosts must remain uncallable. Do not fake Online state, bypass a lease, or enable a disabled button solely to make a screenshot look ready.

Before handing over a call build, identify the normal-user and host sessions actually in use. Explain whether a disabled control comes from offline presence, a disabled channel, test admission, a stale response, or a stale APK. Preserve the Safety handoff and the current local/test boundary.

## Handoff

Report the APK path/download link, measured size, build mode/ABI, meaningful checks, and any remaining physical-device acceptance. Keep the [detailed size budget](docs/engineering/mobile-size-budget.md) and [foreground calling runbook](docs/engineering/foreground-voice-calls.md) aligned with the implementation.
