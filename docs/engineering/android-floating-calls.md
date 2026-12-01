# Android floating video and background call lifetime

## Current development implementation

The local `codex/android-background-calls` branch now connects the minimize control to Android's native picture-in-picture (PiP) window for an active video call. Voice minimization sends the app to the background and retains the ongoing call notification. This is a development candidate, not physical-device acceptance or a production release.

`DILKI_BACKGROUND_CALLS=true` enables the Android call service and PiP adapter alongside the existing `dev` flavor and voice-call gate. The ignored local development defines now opt into this feature so the next phone build can exercise it. The ordinary constructor/build default remains off, and the existing backend local/test account allowlist and production admission guard remain intact. The previous local defines are preserved in `.local/voice/dev-before-pip.json`.

The [FCM integration](android-firebase-setup.md) remains separate. Receiving an invitation does not start media or PiP. The idle host's existing 45-second availability lease is unchanged. [iOS runtime work](ios-calling-handoff.md) remains deferred by Rahul's instruction.

## User behavior

- **Video:** after the call becomes active, tap Minimize or go Home to enter native PiP on a supported device. Android owns moving, resizing, expanding and closing the floating window. The compact canvas shows the same remote video and, when active, a small local preview. Full-screen controls, banners and sheets are hidden.
- **Voice:** tap Minimize or go Home to continue through the ongoing call notification. Voice calls do not create a fake floating video window.
- **Controls:** the PiP menu and ongoing notification expose Mute/Unmute and End. Notification Return restores the existing call. Native actions carry the current call identity and lease; old actions cannot affect a newer call.
- **Camera:** a camera already enabled with consent may continue while PiP is visible. Stashing/hiding PiP, screen lock, or leaving visible video pauses camera while retaining audio. Returning does not silently enable a camera that was turned off. Enable it again from the full-screen call controls.
- **Closing PiP:** pauses camera and retains audio with the ongoing notification. End is the explicit hang-up action. End from either participant, logout or service failure releases media and native presentation.
- **Unsupported/disabled PiP:** the call remains visible and explains the fallback. A working call service still allows background audio; if the service cannot start, keep Dilki open. Microphone permission and a visible start remain required. Notification denial does not reject the call service.

PiP requires Android 8/API 26 or newer and the device's PiP capability/permission. Android 7 retains the audio path. No draw-over-other-apps permission or second calling SDK is added. An active call cannot survive OS process termination or force-stop by promise; server deadlines remain cleanup authority.

## Ownership and lifecycle

The existing provider-owned LiveKit room, microphone/camera controls and authenticated call session remain the only media connection. PiP uses the existing activity and current tracks. Presentation changes never call a second room connect. The controller retains its reconciliation/event lifetime while the native service owns an acknowledged call.

The microphone service starts from a visible activity after permission. Its camera service type is added only after actual authorized camera publication while visible; background callbacks cannot grant a new camera type. PiP state, screen visibility, stashing and keyguard checks control whether capture may continue. Repeated identical presentation/media updates are suppressed.

Android 12+ uses auto-enter only while a video call is active on the call screen. Older supported versions use the Home callback. Login, ringing, verification, reporting and ended screens do not authorize auto-entry. Source bounds, native actions and actual PiP callbacks are wired through the call bridge.

An activity removed from PiP must not destroy the engine before Dart can send its final authenticated end request. A bounded 30-second silent cleanup grace retains a detached engine after media/service teardown; no microphone or camera remains open for that grace. A new activity can reuse it. The existing backend deadline remains the fallback if the OS kills the process.

### Screen-lock regression

A caller reported that locking the phone ended calls. Source inspection found an application-owned notification gate: a disabled notification permission/channel rejected service startup, foreground media continued, and the root pause handler then ended the unprotected call as `DROPPED`. The Android service no longer uses notification permission/channel visibility as a start prerequisite. It always supplies the required foreground-service notification; when notifications are denied, Android exposes foreground-service activity through Active apps instead of the normal drawer. Microphone consent, visible-activity startup, native startup acknowledgement and stale-call protections remain required. See [Android notification permission](https://developer.android.com/develop/ui/compose/notifications/notification-permission).

The unit regression follows a normal caller with notifications blocked through pause, route disposal and explicit end/logout/service loss. Native startup/failure logs use the `DilkiCall` tag without tokens or caller identity. This fixes the source-confirmed rejection path; it does not establish that the unavailable physical caller phone had that exact permission state. Recheck its installed APK and service logs during a real two-way lock-screen test before closing physical acceptance.

Translucent in-call sheets keep the rendered camera visible while separately disabling PiP entry. Opaque pages, screen lock and hidden/stashed placement still suppress camera; returning does not enable it automatically. A terminal pinned call defers the summary until visible resume outside PiP. See the [review follow-up](android-calling-review.md).

## Verification and physical acceptance

Automated checks cover compact rendering/full-screen restoration, no extra media connect during placement changes, stale PiP leases, end during pending entry, camera suspension/preservation and native eligibility for active video versus other screens. The existing voice/video, FCM and foreground cleanup checks run alongside them. The original workspace has the preserved profile-test failures documented in the branch guide; those edits are excluded from the PR.

Rahul chose to continue code checks and connect the host phone later. Only the caller emulator is currently attached. A passing unit test or compiled APK does not prove native PiP transitions, screen-lock audio or two-way media on phones.

Use two allowlisted Android accounts/devices when the host phone is connected:

1. Install the exact size-checked profile ARM64 APK with an update install. Preserve sessions. Grant microphone/camera/notifications and ensure Android allows PiP for Dilki.
2. Open the host app, enable the desired channel and tap Go Online. Confirm the real backend reports eligibility before dialing.
3. Establish and verify two-way voice first. Go Home, open another app and lock/unlock the screen. Check ongoing-notification Mute, End and Return, plus remote hang-up.
4. Establish video. Use Minimize and Home repeatedly, drag/resize/expand PiP, then restore full screen. Confirm actual remote/local video and that the same room remains connected.
5. Turn camera off before minimizing; verify it stays off. Stash/close PiP and lock the screen; camera must pause while audio continues. Return without automatic camera activation.
6. End from PiP, notification and the remote participant. Repeat logout, denied notifications/PiP, an interrupted entry and a delayed action from an old call. No service, notification, mic or camera may remain active after termination.
7. Check Bluetooth, speaker/earpiece routing, network changes and an OS call interruption. Repeat on both supported physical phones before calling this stage accepted.

The [shared plan](android-background-calling-plan.md) retains the later background-availability and capacity gates. This work does not certify 100,000 users or add iPhone support.

### Current candidate evidence

The size-controlled profile ARM64 APK with the incoming-screen and screen-lock fix is **48,314,487 bytes (48.31 MB)**, package `in.dilki.mobile.dev`, code 2001. SHA-256: `66f1843297e0feab54083b5a2be160cc385d8174f340922735885f3f3a5b5134`. Fresh AOT build ID: `fa292fd0a43d170822eabed648df43d6`. The build helper verified freshness and the 50,000,000-byte budget. The installed emulator APK and served download match that hash, with app data preserved.

The PR review follow-up passes 18 native tests and 181 backend tests, including new lifecycle, delivery, clock-skew and worker concurrency regressions. Focused analysis, generated localization, the content gate and documentation checks passed. The original workspace still reports 18 preserved profile-test issues; those unrelated edits are excluded from this PR. The isolated PR checkout passes the full mobile gate: 1,388 tests, with 440 parity checks skipped because reference PNGs are absent. Proof is recorded in ignored `.local/voice/pr39-review-proof.json`; the previous PiP artifact evidence remains in `.local/voice/pip-proof.json`. Actual screen-lock audio on the caller phone and two-phone PiP/media acceptance remain pending.

## Rollback

Drain active calls before changing media ownership. Set `DILKI_BACKGROUND_CALLS=false` for a new build to restore foreground-only call lifetime; native PiP is not armed without an acknowledged call. Keep FCM's independent gates and the additive backend data. Never uninstall or clear sessions as rollback.

## Primary references

- [Android native PiP](https://developer.android.com/develop/ui/views/picture-in-picture)
- [Android foreground-service types](https://developer.android.com/develop/background-work/services/fgs/service-types)
